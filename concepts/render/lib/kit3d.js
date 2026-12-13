// UI v2 3D kit: toon-shaded, outlined models + two render layers.
//  - backdrop(canvas, kind)  : a world shot behind the UI ('seabed' or 'island')
//  - mountIcons(canvas)      : renders a model into every element with data-model="name",
//                              fitted to that element's box, so the layout drives placement.
import * as THREE from 'three';
export { THREE };

const V = (x, y, z) => new THREE.Vector3(x, y, z);
const LINE = 0x06202b;

// ---------- toon materials ----------
const ramp = (() => {
  const t = new THREE.DataTexture(new Uint8Array([84, 150, 214, 255]), 4, 1, THREE.RedFormat);
  t.minFilter = t.magFilter = THREE.NearestFilter; t.generateMipmaps = false; t.needsUpdate = true; return t;
})();
const cache = new Map();
export function mat(color, o = {}) {
  const key = color + JSON.stringify(o);
  if (!cache.has(key)) cache.set(key, new THREE.MeshToonMaterial({ color, gradientMap: ramp, ...o }));
  return cache.get(key);
}
const glow = (color, k = .9) => mat(color, { emissive: color, emissiveIntensity: k });
const INK = () => mat(0x0b1218);
const WHITE = () => mat(0xffffff);

function mesh(geo, m, p = [0, 0, 0], r = [0, 0, 0], s = [1, 1, 1]) {
  const o = new THREE.Mesh(geo, m); o.position.set(...p); o.rotation.set(...r); o.scale.set(...s); return o;
}
const ball = (r, d = 1) => new THREE.IcosahedronGeometry(r, d);
// a tapered cylinder from a point along a direction
function rod(from, dir, len, rad, m, tip = .6) {
  const o = new THREE.Mesh(new THREE.CylinderGeometry(rad * tip, rad, len, 7), m);
  const d = dir.clone().normalize();
  o.position.copy(from.clone().add(d.clone().multiplyScalar(len / 2)));
  o.quaternion.setFromUnitVectors(V(0, 1, 0), d); return o;
}
// cartoon eye: white ball + black pupil + glint, looking along +z by default
function eye(g, x, y, z, r = .22, look = V(0, 0, 1)) {
  const e = mesh(ball(r, 2), WHITE(), [x, y, z]); g.add(e);
  const l = look.clone().normalize();
  g.add(mesh(ball(r * .62, 2), INK(), [x + l.x * r * .55, y + l.y * r * .55, z + l.z * r * .55]));
  const gl = mesh(ball(r * .2, 1), WHITE(), [x + l.x * r * .9 + r * .2, y + l.y * r * .9 + r * .25, z + l.z * r * .9]); gl.userData.noOutline = true; g.add(gl);
}
function finShape(w, h, notch = .82) {
  const s = new THREE.Shape(); s.moveTo(0, 0); s.lineTo(w, h / 2); s.lineTo(w * notch, 0); s.lineTo(w, -h / 2); s.lineTo(0, 0); return s;
}
function fin(w, h, d, color, notch) {
  const g = new THREE.ExtrudeGeometry(finShape(w, h, notch), { depth: d, bevelEnabled: false }); g.translate(0, 0, -d / 2);
  return new THREE.Mesh(g, mat(color));
}
function sail(w, h, d, color) { // a dorsal-style triangle standing up from its base
  const s = new THREE.Shape(); s.moveTo(0, 0); s.quadraticCurveTo(w * .25, h * .9, w * .45, h); s.lineTo(w, 0); s.lineTo(0, 0);
  const g = new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false }); g.translate(-w / 2, 0, -d / 2); return new THREE.Mesh(g, mat(color));
}

// ---------- outlines (inverted hull, constant screen thickness) ----------
const outlineMat = new THREE.MeshBasicMaterial({ color: LINE, side: THREE.BackSide });
export function addOutlines(root, px = 3.2) {
  root.updateMatrixWorld(true);
  const list = []; root.traverse(o => { if (o.isMesh && !o.userData.noOutline && !o.userData.isOutline) list.push(o); });
  for (const m of list) {
    const geo = m.geometry; geo.computeBoundingSphere();
    const s = new THREE.Vector3().setFromMatrixScale(m.matrixWorld); const k = (s.x + s.y + s.z) / 3;
    const r = geo.boundingSphere.radius * k; if (r <= 0) continue;
    const f = (r + px) / r; const c = geo.boundingSphere.center;
    const g2 = geo.clone(); g2.translate(-c.x, -c.y, -c.z); g2.scale(f, f, f); g2.translate(c.x, c.y, c.z);
    const o = new THREE.Mesh(g2, outlineMat); o.userData.isOutline = true; m.add(o);
  }
}

// ---------- models ----------
export const models = {
  // ===== bait =====
  worm() {
    const g = new THREE.Group(); const N = 11;
    for (let i = 0; i < N; i++) {
      const t = i / (N - 1); const r = .36 - Math.abs(t - .45) * .16;
      g.add(mesh(ball(r), mat(i === 3 ? 0xe0708f : 0xf7a3bb), [(t - .5) * 4.2, Math.sin(t * Math.PI * 2.2) * .55, Math.cos(t * Math.PI * 1.4) * .25]));
    }
    eye(g, 2.0, .28, .26, .13);
    g.userData.view = [.35, -.25, 0];
    return g;
  },
  shrimp() {
    const g = new THREE.Group(); const R = 1.15; const N = 8;
    const at = a => V(Math.cos(a) * R, Math.sin(a) * R, 0);
    let last = 0;
    for (let i = 0; i < N; i++) {
      const a = -.25 + i * .43; last = a; const r = .52 - i * .045;
      g.add(mesh(ball(r), mat(i % 2 ? 0xff9a57 : 0xffb682), at(a).toArray(), [0, 0, a], [1.2, .92, .92]));
      if (i > 0 && i < 6) { const p = at(a); g.add(rod(p.clone().multiplyScalar(.72), p.clone().negate(), .38, .05, mat(0xffc79a))); }
    }
    const tb = last + .12; const tail = fin(.85, 1.0, .1, 0xff7a3a, .62); tail.position.copy(at(tb)); tail.rotation.z = Math.atan2(Math.cos(tb), -Math.sin(tb)); g.add(tail);
    const head = at(-.25);
    eye(g, head.x + .12, head.y + .22, .42, .15, V(.4, 0, 1));
    g.add(rod(head.clone().add(V(.4, -.05, .1)), V(1, -.35, 0), 1.6, .04, mat(0xff7a3a)));
    g.add(rod(head.clone().add(V(.4, .05, -.1)), V(1, .1, 0), 1.3, .04, mat(0xff7a3a)));
    g.userData.view = [.3, .3, 0];
    return g;
  },
  squid() {
    const g = new THREE.Group(); const C = 0xb07cff, D = 0x8d55e6;
    g.add(mesh(new THREE.ConeGeometry(.75, 2.4, 10), mat(C), [0, 1.35, 0]));
    g.add(mesh(ball(.72, 2), mat(C), [0, .1, 0], [0, 0, 0], [1, .9, 1]));
    const f = sail(1.0, .8, .08, D); const f1 = f.clone(); f1.position.set(.3, 2.0, 0); f1.rotation.z = -1.1; g.add(f1);
    const f2 = f.clone(); f2.position.set(-.3, 2.0, 0); f2.rotation.z = 1.1; g.add(f2);
    for (let i = 0; i < 8; i++) {
      const a = i / 8 * Math.PI * 2; const x = Math.cos(a) * .42, z = Math.sin(a) * .42;
      g.add(rod(V(x, -.4, z), V(x * .5, -1, z * .5), 1.3 + (i % 2) * .4, .13, mat(i % 2 ? D : C), .35));
    }
    eye(g, .36, .25, .55, .22); eye(g, -.36, .25, .55, .22);
    g.userData.view = [.15, .4, -.1];
    return g;
  },
  glowLure() {
    const g = new THREE.Group();
    g.add(mesh(ball(.85, 2), mat(0xbfe9ff), [0, 0, 0], [0, 0, 0], [1.7, 1, .9]));
    const b = mesh(ball(.62, 2), glow(0x5ff2ff, 1.1), [.1, -.36, 0], [0, 0, 0], [1.6, .55, .78]); g.add(b);
    g.add(mesh(new THREE.BoxGeometry(1.1, .12, .7), mat(0xe3f4ff), [1.75, -.15, 0], [0, 0, -.35]));
    const t = fin(.8, .9, .1, 0x8fd4ff, .65); t.position.set(-1.35, 0, 0); t.rotation.y = Math.PI; g.add(t);
    eye(g, .95, .25, .55, .22, V(.5, 0, 1));
    const steel = mat(0xb9c4cc);
    [[.35, -.95], [-.75, -.85]].forEach(([x, y]) => {
      g.add(mesh(new THREE.CylinderGeometry(.035, .035, .35, 5), steel, [x, y + .15, 0]));
      g.add(mesh(new THREE.TorusGeometry(.17, .04, 5, 12, Math.PI * 1.3), steel, [x, y - .1, 0], [0, 0, 2.4]));
    });
    g.userData.view = [.2, -.5, -.08];
    return g;
  },
  goldenBait() {
    const g = new THREE.Group(); const gold = mat(0xffc93c, { emissive: 0x6a4000, emissiveIntensity: .35 }); const steel = mat(0xc4ccd4);
    const s = new THREE.Shape();
    s.moveTo(0, 1.35); s.quadraticCurveTo(.95, .75, .85, -.35); s.quadraticCurveTo(.6, -1.45, 0, -1.55);
    s.quadraticCurveTo(-.6, -1.45, -.85, -.35); s.quadraticCurveTo(-.95, .75, 0, 1.35);
    const blade = new THREE.ExtrudeGeometry(s, { depth: .12, bevelEnabled: true, bevelThickness: .12, bevelSize: .1, bevelSegments: 2, curveSegments: 8 });
    blade.translate(0, 0, -.06);
    const p = blade.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, p.getZ(i) - .22 * p.getX(i) * p.getX(i));
    blade.computeVertexNormals(); g.add(new THREE.Mesh(blade, gold));
    g.add(mesh(new THREE.SphereGeometry(.3, 12, 8), mat(0xffe9a0), [-.3, .55, .22], [0, 0, 0], [1, .5, .3])); // shine
    g.add(mesh(new THREE.TorusGeometry(.2, .05, 6, 16), steel, [0, 1.62, 0]));
    g.add(mesh(new THREE.TorusGeometry(.14, .045, 6, 14), steel, [0, -1.78, 0]));
    for (let k = 0; k < 3; k++) g.add(mesh(new THREE.TorusGeometry(.22, .045, 5, 12, Math.PI * 1.2), steel, [0, -2.15, 0], [0, k * 2.09, Math.PI * .9]));
    g.add(mesh(new THREE.SphereGeometry(.2, 12, 10), mat(0xe8323a), [.25, .55, .22]));
    const star = (x, y, z, sz) => { const m = glow(0xfff1b0, 1.0);
      const a = mesh(new THREE.OctahedronGeometry(sz, 0), m, [x, y, z], [0, 0, 0], [1, .22, .22]); a.userData.noOutline = true; g.add(a);
      const b = mesh(new THREE.OctahedronGeometry(sz, 0), m, [x, y, z], [0, 0, 0], [.22, 1, .22]); b.userData.noOutline = true; g.add(b); };
    star(1.15, 1.05, .3, .34); star(-1.05, .35, .3, .24); star(.95, -1.05, .3, .2);
    g.userData.view = [.15, -.35, -.28];
    return g;
  },

  // ===== sea life =====
  seaStar() {
    const g = new THREE.Group(); const s = new THREE.Shape();
    for (let i = 0; i <= 10; i++) { const a = Math.PI / 2 + i * Math.PI / 5; const r = i % 2 ? .72 : 1.65; const p = [Math.cos(a) * r, Math.sin(a) * r]; i ? s.lineTo(...p) : s.moveTo(...p); }
    const geo = new THREE.ExtrudeGeometry(s, { depth: .28, bevelEnabled: true, bevelThickness: .22, bevelSize: .22, bevelSegments: 3 });
    geo.translate(0, 0, -.14); g.add(new THREE.Mesh(geo, mat(0xff8a4c)));
    for (let i = 0; i < 5; i++) { const a = Math.PI / 2 + i * 2 * Math.PI / 5;
      for (let k = 1; k <= 3; k++) { const d = .45 + k * .3; const b = mesh(ball(.09 - k * .012, 1), mat(0xffd2a6), [Math.cos(a) * d, Math.sin(a) * d, .4]); b.userData.noOutline = true; g.add(b); } }
    eye(g, -.28, .22, .4, .2); eye(g, .28, .22, .4, .2);
    const smile = mesh(new THREE.TorusGeometry(.17, .045, 6, 12, Math.PI), INK(), [0, -.12, .42], [0, 0, Math.PI]); smile.userData.noOutline = true; g.add(smile);
    g.userData.view = [-.35, .3, .12];
    return g;
  },
  crab() {
    const g = new THREE.Group(); const R = 0xff5e3e, D = 0xd94329, B = 0xffc0a2;
    g.add(mesh(ball(1.2, 2), mat(R), [0, 0, 0], [0, 0, 0], [1.3, .62, 1.0]));
    g.add(mesh(ball(1.0, 2), mat(B), [.1, -.25, 0], [0, 0, 0], [1.15, .32, .85]));
    for (const z of [-.38, .38]) { g.add(rod(V(.6, .4, z), V(.1, 1, 0), .5, .08, mat(R), .9)); eye(g, .66, 1.0, z, .19, V(1, 0, 0)); }
    for (const s of [-1, 1]) {
      g.add(rod(V(1.05, .05, s * .8), V(.7, .45, s * .6), .95, .15, mat(R), .85));
      g.add(mesh(ball(.46, 2), mat(D), [1.85, .55, s * 1.25], [0, 0, 0], [1.25, .85, .8]));
      g.add(mesh(new THREE.ConeGeometry(.2, .75, 7), mat(D), [2.45, .8, s * 1.25], [0, 0, -1.2]));
      g.add(mesh(new THREE.ConeGeometry(.16, .6, 7), mat(D), [2.35, .32, s * 1.25], [0, 0, -2.0]));
      for (let i = 0; i < 3; i++) g.add(rod(V(.2 - i * .45, -.1, s * .85), V(-.15, -.55, s * 1), 1.05, .09, mat(R), .5));
    }
    g.userData.view = [.42, -.62, 0];
    return g;
  },
  seahorse() {
    const g = new THREE.Group(); const Y = 0xffc934, L = 0xffe58c;
    const N = 9;
    for (let i = 0; i < N; i++) { const t = i / (N - 1); const y = 1.25 - t * 2.4; const x = .38 * Math.sin(t * Math.PI) - .05; const r = .5 - Math.abs(t - .35) * .32;
      g.add(mesh(ball(r, 2), mat(i % 2 ? Y : 0xf7b928), [x, y, 0], [0, 0, 0], [1, .85, .9]));
      if (i > 1 && i < 7) { const ridge = mesh(new THREE.TorusGeometry(r * .9, .05, 5, 14, Math.PI), mat(L), [x + .08, y, 0], [0, Math.PI / 2, -Math.PI / 2]); ridge.userData.noOutline = true; g.add(ridge); } }
    for (let i = 0; i < 9; i++) { const a = -Math.PI / 2 + i * .65; const r = .55 - i * .045; const rad = .17 - i * .012;
      g.add(mesh(ball(rad, 1), mat(Y), [-.15 + Math.cos(a) * r, -1.55 + Math.sin(a) * r, 0])); }
    g.add(mesh(ball(.5, 2), mat(Y), [.0, 1.75, 0], [0, 0, 0], [1.05, .9, .85]));
    g.add(rod(V(.35, 1.62, 0), V(1, -.3, 0), .8, .16, mat(0xf7b928), .8));
    for (let k = 0; k < 3; k++) g.add(mesh(new THREE.ConeGeometry(.08, .3, 5), mat(L), [-.15 + k * .17, 2.22 - k * .02, 0], [0, 0, .3 - k * .3]));
    const dorsal = fin(.75, .9, .06, 0xffa61c, .7); dorsal.position.set(-.3, .0, 0); dorsal.rotation.y = Math.PI; g.add(dorsal);
    eye(g, .22, 1.85, .38, .17, V(.5, 0, 1));
    g.userData.view = [0, -.45, 0];
    return g;
  },
  jelly() {
    const g = new THREE.Group(); const P = 0xff8fd3;
    g.add(mesh(new THREE.SphereGeometry(1.3, 24, 12, 0, Math.PI * 2, 0, Math.PI / 2), mat(P), [0, 0, 0], [0, 0, 0], [1, .82, 1]));
    const core = mesh(new THREE.SphereGeometry(.75, 18, 10, 0, Math.PI * 2, 0, Math.PI / 2), glow(0xffd0f0, .7), [0, .02, 0], [0, 0, 0], [1, .8, 1]); core.userData.noOutline = true; g.add(core);
    g.add(mesh(new THREE.TorusGeometry(1.22, .13, 8, 28), mat(0xff6fc0), [0, 0, 0], [Math.PI / 2, 0, 0]));
    for (let k = 0; k < 4; k++) { const a = k * Math.PI / 2 + .4;
      for (let i = 0; i < 7; i++) { const y = -.25 - i * .32; const w = Math.sin(i * .9 + k) * .18;
        g.add(mesh(ball(.16 - i * .012, 1), mat(0xffb3e2), [Math.cos(a) * (.35 + w), y, Math.sin(a) * (.35 + w)])); } }
    for (let k = 0; k < 10; k++) { const a = k / 10 * Math.PI * 2;
      g.add(rod(V(Math.cos(a) * 1.05, -.05, Math.sin(a) * 1.05), V(Math.sin(k) * .15, -1, 0), 1.6 + (k % 3) * .35, .05, mat(0xff9fd8), .4)); }
    eye(g, -.36, .45, 1.03, .17); eye(g, .36, .45, 1.03, .17);
    g.userData.view = [.12, .2, 0];
    return g;
  },
  puffer() {
    const g = new THREE.Group();
    const body = mesh(ball(1.25, 1), mat(0xf1cf63)); g.add(body);
    g.add(mesh(ball(1.1, 2), mat(0xfff6e0), [.12, -.5, .12], [0, 0, 0], [1, .62, 1]));
    const pos = body.geometry.attributes.position, seen = new Set();
    for (let i = 0; i < pos.count; i++) {
      const v = new THREE.Vector3().fromBufferAttribute(pos, i); const k = v.toArray().map(n => n.toFixed(2)).join();
      if (seen.has(k) || v.x > .95 || v.y < -.55) continue; seen.add(k);
      const s = mesh(new THREE.ConeGeometry(.1, .36, 5), mat(0xc79a2e)); s.position.copy(v.clone().multiplyScalar(1.07));
      s.lookAt(v.clone().multiplyScalar(3)); s.rotateX(Math.PI / 2); s.userData.noOutline = true; g.add(s);
    }
    const tail = fin(.9, 1.1, .12, 0xe8a93a); tail.position.set(-1.15, .05, 0); tail.rotation.y = Math.PI; g.add(tail);
    g.add(mesh(new THREE.TorusGeometry(.17, .07, 6, 12), mat(0xe07a5a), [1.27, -.12, 0], [0, Math.PI / 2, 0]));
    eye(g, .85, .38, .72, .24, V(.6, 0, 1));
    g.userData.view = [.1, -.55, 0];
    return g;
  },
  octopus() {
    const g = new THREE.Group(); const C = 0xe8577f, U = 0xff9ab6;
    g.add(mesh(ball(1.0, 2), mat(C), [0, 1.0, 0], [0, 0, 0], [1, 1.18, 1]));
    for (let k = 0; k < 8; k++) { const a0 = k / 8 * Math.PI * 2 + .2;
      for (let i = 0; i < 9; i++) { const t = i / 8; const a = a0 + .5 * t; const r = .55 + 1.7 * t;
        g.add(mesh(ball(.3 - t * .2, 1), mat(i % 2 ? C : U), [Math.cos(a) * r, .05 - .25 * t + .7 * t * t, Math.sin(a) * r])); } }
    eye(g, -.36, .95, .82, .24); eye(g, .36, .95, .82, .24);
    const smile = mesh(new THREE.TorusGeometry(.14, .04, 6, 12, Math.PI), INK(), [0, .58, .95], [0, 0, Math.PI]); smile.userData.noOutline = true; g.add(smile);
    g.userData.view = [.4, .3, 0];
    return g;
  },
  turtle() {
    const g = new THREE.Group(); const S = 0x3f8f45, P = 0x86cf5f, K = 0x9cd97c;
    g.add(mesh(new THREE.SphereGeometry(1.3, 22, 12, 0, Math.PI * 2, 0, Math.PI / 2), mat(S), [0, 0, 0], [0, 0, 0], [1.25, .6, 1]));
    const plates = [[0, 0], [.75, 0], [-.75, 0], [.38, .62], [-.38, .62], [.38, -.62], [-.38, -.62]];
    plates.forEach(([x, z]) => { const nx = x / (1.3 * 1.25), nz = z / 1.3; const y = .6 * 1.3 * Math.sqrt(Math.max(0, 1 - nx * nx - nz * nz));
      const pl = mesh(new THREE.CylinderGeometry(.3, .3, .07, 6), mat(P), [x, y - .02, z]); pl.lookAt(x * .45, y + 1.3, z * .9); pl.rotateX(Math.PI / 2); pl.userData.noOutline = true; g.add(pl); });
    g.add(mesh(new THREE.TorusGeometry(1.3, .1, 6, 30), mat(0x2f7436), [0, 0, 0], [Math.PI / 2, 0, 0], [1.25, 1, 1]));
    g.add(mesh(ball(1.0, 2), mat(0xe6d79a), [0, -.08, 0], [0, 0, 0], [1.55, .2, 1.2]));
    g.add(mesh(ball(.42, 2), mat(K), [1.95, .2, 0], [0, 0, 0], [1.15, .95, .95]));
    g.add(rod(V(1.4, .05, 0), V(1, .25, 0), .5, .26, mat(K), .9));
    eye(g, 2.2, .38, .3, .13, V(.6, 0, 1)); eye(g, 2.2, .38, -.3, .13, V(.6, 0, -1));
    for (const s of [-1, 1]) {
      g.add(mesh(ball(.6, 1), mat(K), [.85, -.05, s * 1.35], [0, s * .55, 0], [1.6, .16, .55]));
      g.add(mesh(ball(.42, 1), mat(K), [-1.25, -.05, s * .95], [0, s * -.6, 0], [1.3, .16, .5]));
    }
    g.userData.view = [.5, -.6, 0];
    return g;
  },
  hammerhead() {
    const g = new THREE.Group(); const G = 0x7f9fb3, W = 0xeaf2f5;
    g.add(mesh(ball(1, 2), mat(G), [0, 0, 0], [0, 0, 0], [2.3, .72, .78]));
    g.add(mesh(ball(1, 2), mat(W), [.1, -.22, 0], [0, 0, 0], [2.05, .42, .66]));
    g.add(mesh(new THREE.CylinderGeometry(.24, .24, 2.0, 10), mat(G), [2.25, .05, 0], [Math.PI / 2, 0, 0], [1.6, 1, .55]));
    eye(g, 2.3, .14, 1.02, .14, V(.4, 0, 1)); eye(g, 2.3, .14, -1.02, .14, V(.4, 0, -1));
    const d = sail(1.1, 1.25, .1, 0x6e8ea3); d.position.set(-.2, .55, 0); g.add(d);
    const t1 = fin(1.25, 1.7, .1, 0x6e8ea3, .55); t1.position.set(-2.15, .05, 0); t1.rotation.set(0, Math.PI, -.15); g.add(t1);
    for (const s of [-1, 1]) { const p = sail(.9, .8, .08, 0x6e8ea3); p.position.set(.6, -.4, s * .55); p.rotation.set(s * -1.9, 0, -.4); g.add(p); }
    g.add(mesh(new THREE.BoxGeometry(.4, .06, .5), INK(), [1.85, -.22, 0]));
    g.userData.view = [.25, -.55, 0];
    return g;
  },
  manta() {
    const g = new THREE.Group(); const s = new THREE.Shape();
    s.moveTo(1.4, 0); s.quadraticCurveTo(.4, 1.3, -.4, 2.8); s.quadraticCurveTo(-.5, 1.1, -1.2, 0);
    s.quadraticCurveTo(-.5, -1.1, -.4, -2.8); s.quadraticCurveTo(.4, -1.3, 1.4, 0);
    const geo = new THREE.ExtrudeGeometry(s, { depth: .18, bevelEnabled: true, bevelThickness: .14, bevelSize: .14, bevelSegments: 2, curveSegments: 8 });
    geo.rotateX(-Math.PI / 2);
    const p = geo.attributes.position; const lift = (x, z) => .55 * Math.pow(Math.abs(z) / 2.8, 1.7) + .3 * Math.max(0, 1 - (x * x + z * z) / 1.6);
    for (let i = 0; i < p.count; i++) p.setY(i, p.getY(i) + lift(p.getX(i), p.getZ(i)));
    geo.computeVertexNormals(); g.add(new THREE.Mesh(geo, mat(0x2c4c74)));
    const belly = new THREE.Mesh(geo.clone(), mat(0xe9f1f6)); belly.scale.set(.82, .4, .7); belly.position.y = -.16; g.add(belly);
    for (const z of [-.42, .42]) g.add(mesh(new THREE.ConeGeometry(.12, .55, 6), mat(0x2c4c74), [1.55, .3, z], [0, 0, -Math.PI / 2 + .3]));
    g.add(rod(V(-1.1, .25, 0), V(-1, -.05, 0), 2.2, .07, mat(0x1f3a5c), .3));
    eye(g, 1.2, .5, .5, .13, V(.6, .3, 1)); eye(g, 1.2, .5, -.5, .13, V(.6, .3, -1));
    [[.2, .9], [-.2, -1.0], [.4, -.4]].forEach(([x, z]) => { const d = mesh(new THREE.CylinderGeometry(.12, .12, .04, 8), mat(0x8fb6d9), [x, .42 + lift(x, z), z]); d.userData.noOutline = true; g.add(d); });
    g.userData.view = [.55, -.5, .1];
    return g;
  },
  narwhal() {
    const g = new THREE.Group(); const B = 0x9db7cb, W = 0xe8f0f5, Sp = 0x6c879c;
    g.add(mesh(ball(1, 2), mat(B), [0, 0, 0], [0, 0, 0], [2.2, .88, .88]));
    g.add(mesh(ball(1, 2), mat(W), [.15, -.28, 0], [0, 0, 0], [1.95, .5, .74]));
    [[-.4, .78, .3], [.5, .8, -.2], [-1.2, .55, -.3], [1.1, .6, .35], [0, .86, -.05], [-.9, .62, .4]].forEach(([x, y, z]) => {
      const d = mesh(new THREE.CircleGeometry(.12, 8), mat(Sp), [x, y, z]); d.lookAt(x * 1.2, y * 3, z * 3); d.userData.noOutline = true; g.add(d); });
    g.add(mesh(new THREE.ConeGeometry(.11, 2.9, 7), mat(0xf6efd9), [3.55, .3, 0], [0, 0, -Math.PI / 2 + .06]));
    for (let k = 0; k < 6; k++) { const r = mesh(new THREE.TorusGeometry(.1 - k * .014, .022, 4, 10), mat(0xd8cfb3), [2.35 + k * .4, .3 + k * .025, 0], [0, Math.PI / 2, 0]); r.userData.noOutline = true; g.add(r); }
    for (const s of [-1, 1]) g.add(mesh(ball(.55, 1), mat(B), [-2.3, .05, s * .48], [0, s * .5, 0], [1.1, .16, .55]));
    for (const s of [-1, 1]) g.add(mesh(ball(.4, 1), mat(B), [.9, -.45, s * .7], [s * .4, s * .7, 0], [1.1, .16, .45]));
    eye(g, 1.5, .18, .6, .14, V(.5, 0, 1));
    const smile = mesh(new THREE.TorusGeometry(.18, .04, 5, 12, Math.PI * .8), INK(), [1.95, -.08, .48], [0, .5, Math.PI * 1.1]); smile.userData.noOutline = true; g.add(smile);
    g.userData.view = [.2, -.45, 0];
    return g;
  },

  // ===== decor =====
  coral() {
    const g = new THREE.Group(); const C = 0xff6a2c, T = 0xffa05c;
    const branch = (from, dir, len, rad, depth) => {
      g.add(rod(from, dir, len, rad, mat(C), .78));
      const end = from.clone().add(dir.clone().normalize().multiplyScalar(len));
      if (depth === 0) { g.add(mesh(ball(rad * .95, 1), mat(T), end.toArray())); return; }
      const side = V(dir.y, -dir.x, 0).normalize();
      branch(end, dir.clone().normalize().add(side.clone().multiplyScalar(.55)), len * .78, rad * .74, depth - 1);
      branch(end, dir.clone().normalize().add(side.clone().multiplyScalar(-.5)).add(V(0, 0, .3)), len * .72, rad * .7, depth - 1);
    };
    branch(V(0, 0, 0), V(0, 1, 0), 1.1, .26, 3);
    branch(V(.2, .2, .2), V(.8, 1, .1), .9, .2, 2);
    g.add(mesh(ball(.45, 1), mat(0x7a4fc0), [-.6, -.05, .2], [0, 0, 0], [1, .7, 1]));
    for (let i = 0; i < 4; i++) g.add(mesh(new THREE.CylinderGeometry(.13, .1, .5 + i * .12, 8, 1, true), mat(0xff8f3c), [.75 + i * .2, .2 + i * .02, .25 - i * .1]));
    g.userData.view = [.1, .2, 0];
    return g;
  },
  seaweed() {
    const g = new THREE.Group();
    const strand = (x, z, h, col, ph) => { const N = 12;
      for (let i = 0; i < N; i++) { const t = i / N; const w = .32 * (1 - t * .6);
        g.add(mesh(new THREE.BoxGeometry(w, h / N * 1.25, .08), mat(col), [x + Math.sin(t * 5 + ph) * .28, t * h, z], [0, 0, Math.cos(t * 5 + ph) * .35])); } };
    strand(0, 0, 4.2, 0x5fbf3a, 0); strand(.5, .2, 3.4, 0xa6d93a, 1.3); strand(-.45, -.1, 3.0, 0x3f9e3a, 2.2); strand(.95, -.2, 2.4, 0x7fcf3a, .7);
    for (let i = 0; i < 3; i++) g.add(mesh(new THREE.CylinderGeometry(.16, .13, .7 + i * .25, 8, 1, true), mat(0x8a4fd0), [-1.0 + i * .28, .3 + i * .1, .3]));
    g.add(mesh(ball(.42, 1), mat(0x3d6f86), [0, 0, .3], [0, 0, 0], [1.6, .6, 1]));
    g.userData.view = [.05, .2, 0];
    return g;
  },
};

// fit any object into a w x h pixel box (ortho units = px)
function fitTo(obj, w, h, pad = .84) {
  const box = new THREE.Box3().setFromObject(obj); const size = box.getSize(new THREE.Vector3()); const c = box.getCenter(new THREE.Vector3());
  const s = Math.min((w * pad) / size.x, (h * pad) / size.y);
  const wrap = new THREE.Group(); obj.position.sub(c); wrap.add(obj); wrap.scale.setScalar(s); return wrap;
}

function lights(scene, k = 1) {
  scene.add(new THREE.HemisphereLight(0xe2f6ff, 0x1a4a60, 1.6 * k));
  const key = new THREE.DirectionalLight(0xffffff, 2.4 * k); key.position.set(-5, 8, 10); scene.add(key);
  const rim = new THREE.DirectionalLight(0x9fe6ff, .9 * k); rim.position.set(6, 3, -8); scene.add(rim);
}
function makeRenderer(canvas, alpha = true) {
  const r = new THREE.WebGLRenderer({ canvas, antialias: true, alpha, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(1600, 1000, false); r.outputColorSpace = THREE.SRGBColorSpace;
  return r;
}

export function mountIcons(canvas) {
  const renderer = makeRenderer(canvas);
  const scene = new THREE.Scene(); lights(scene);
  const cam = new THREE.OrthographicCamera(0, 1600, 0, -1000, -5000, 5000); cam.position.z = 1000;
  document.querySelectorAll('[data-model]').forEach(el => {
    const build = models[el.dataset.model]; if (!build) return;
    const m = build(); const v = m.userData.view || [0, 0, 0];
    m.rotation.set(v[0], v[1], v[2]);
    if (el.dataset.flip) m.scale.x = -1;
    const r = el.getBoundingClientRect(); const pad = parseFloat(el.dataset.pad || '.82');
    const w = fitTo(m, r.width, r.height, pad); w.position.set(r.left + r.width / 2, -(r.top + r.height / 2), 0);
    scene.add(w); addOutlines(w, parseFloat(el.dataset.line || '3'));
  });
  renderer.render(scene, cam);
}

// ---------- world backdrops ----------
function seabed(scene) {
  scene.background = new THREE.Color(0x0f6a86);
  scene.fog = new THREE.Fog(0x1a7f9a, 14, 60);
  const sand = new THREE.PlaneGeometry(160, 160, 60, 60); sand.rotateX(-Math.PI / 2);
  const p = sand.attributes.position;
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), z = p.getZ(i); p.setY(i, Math.sin(x * .25) * .35 + Math.cos(z * .3 + x * .1) * .3); }
  sand.computeVertexNormals(); scene.add(new THREE.Mesh(sand, mat(0xd8c48e)));
  const rocks = [[-9, -6, 2.6], [8, -9, 3.2], [13, -2, 1.8], [-14, -14, 4], [3, -16, 2.4], [-4, -3, 1.2]];
  rocks.forEach(([x, z, s], i) => scene.add(mesh(new THREE.DodecahedronGeometry(s, 0), mat(i % 2 ? 0x3e7484 : 0x355f6e), [x, s * .35, z], [i, i * .7, 0], [1.2, .75, 1])));
  const place = (name, x, z, s, ry = 0) => { const m = models[name](); m.position.set(x, 0, z); m.scale.setScalar(s); m.rotation.y = ry; scene.add(m); };
  place('coral', -7, -2, 1.3, .4); place('coral', 9.5, -5, 1.6, -.6); place('seaweed', -11, -7, 1.5); place('seaweed', 12, -7, 1.7, 1);
  place('seaweed', 4, -12, 1.4, .5); place('coral', -2, -13, 1.2, 1.2);
  const rayMat = new THREE.MeshBasicMaterial({ color: 0xc8f6ff, transparent: true, opacity: .09, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide });
  for (let i = 0; i < 7; i++) { const shaft = new THREE.Mesh(new THREE.PlaneGeometry(2 + (i % 3), 40), rayMat); shaft.position.set(-14 + i * 5, 14, -10 - (i % 2) * 6); shaft.rotation.set(0, 0, .35); scene.add(shaft); }
  const bub = new THREE.MeshBasicMaterial({ color: 0xbff3ff, transparent: true, opacity: .45 });
  for (let i = 0; i < 40; i++) scene.add(mesh(new THREE.SphereGeometry(.08 + (i % 4) * .05, 8, 6), bub, [Math.sin(i * 7.1) * 16, 1 + (i * 1.7) % 12, -4 - (i * 3.3) % 14]));
}

export function backdrop(canvas, kind = 'seabed') {
  const renderer = makeRenderer(canvas, false);
  const scene = new THREE.Scene(); lights(scene, 1.0);
  if (kind === 'seabed') seabed(scene);
  const cam = new THREE.PerspectiveCamera(46, 1.6, .1, 400);
  cam.position.set(0, 5.5, 16); cam.lookAt(0, 4.2, 0);
  renderer.render(scene, cam);
}
