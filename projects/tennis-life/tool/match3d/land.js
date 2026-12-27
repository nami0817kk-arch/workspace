// 土地の景色。会場の外をぐるりと囲む遠景（1枚の絵）・木・砂ぼこりと、空の色。
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { cel } from './look.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z), PI2 = Math.PI * 2;
let seed = 3; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647, pick = a => a[Math.floor(rnd() * a.length)];

// 空と光。dir は日の向き、dusk は夕日の影、flap は旗のはためき
const DUSK_ = { top: 0x4a7ec6, mid: 0xa9cfe6, low: 0xffdcae, lit: [1.10, 1.0, .86], shade: [.62, .57, .82], rim: [1.1, .74, .38], haze: 0xf2d9c0, glow: 1, dusk: 1, dir: [15, 8.6, -5], cloud: .92, flap: 1 };
export const LANDS = {
  '': DUSK_,
  field: { ...DUSK_, ground: 0x7fa65a, tree: 'round' },
  home: { ...DUSK_, ground: 0x9aa873, tree: 'round' },
  hill: { ...DUSK_, ground: 0x86ad5e },
  city: { ...DUSK_, ground: 0xa9adb2 },
  altitude: { top: 0x2c68c0, mid: 0x86c0ea, low: 0xe6f3fa, lit: [1.08, 1.05, 1.0], shade: [.52, .60, .86], rim: [.9, .95, 1.1], haze: 0xdcebf5, glow: .25, dusk: .55, dir: [13, 10, -6], cloud: .75, flap: 1.3, ground: 0x7da05f, tree: 'pine' },
  heat: { top: 0x1677d8, mid: 0x5cbcf0, low: 0xd6f3fb, lit: [1.20, 1.14, .98], shade: [.56, .56, .82], rim: [1.2, 1.05, .7], haze: 0xf4f0dc, glow: .3, dusk: 0, dir: [6, 14, -5], cloud: .55, flap: .7, ground: 0xe3cd96, tree: 'palm' },
  wind: { top: 0x6d9dbd, mid: 0xb4cdd3, low: 0xf0e2c2, lit: [1.05, 1.0, .9], shade: [.62, .62, .78], rim: [1, .85, .6], haze: 0xe6d9bd, glow: .45, dusk: .5, dir: [14, 9, -5], cloud: .95, flap: 2.4, ground: 0xd8c38f, sand: true },
  indoor: { top: 0x141b30, mid: 0x1b2440, low: 0x2a3352, lit: [1.0, 1.02, 1.05], shade: [.50, .52, .74], rim: [.65, .8, 1], haze: 0x27304c, glow: 0, dusk: 0, dir: [15, 8.6, -5], cloud: 0, flap: 0 },
};

// 遠景の絵。横は端でつながるよう、波は整数回。y は地面からの高さ（m）
const R = 112, HIGH = 44, SINK = 4, CW = 4096, CH = 512, K = CH / HIGH;
const DRAW = (() => {
  let c; const Y = m => CH - (m + SINK) * K;
  const ridge = (f, color) => { c.fillStyle = color; c.beginPath(); c.moveTo(0, CH); for (let x = 0; x <= CW; x += 4) c.lineTo(x, Y(f(x / CW))); c.lineTo(CW, CH); c.fill(); };
  const hills = (base, amp, n, k) => u => base + amp * (Math.sin(u * PI2 * n + k) * .6 + Math.sin(u * PI2 * (n * 2 + 1) + k * 2) * .3 + Math.sin(u * PI2 * (n * 5 + 2) + k * 3) * .1);
  const box = (x, w, h, color, y = 0) => { c.fillStyle = color; c.fillRect(x, Y(y + h), w * K, (h + (y ? 0 : SINK)) * K); };
  const bush = (n, lo, hi, colors) => { for (let i = 0; i < n; i++) { const x = rnd() * CW, r = (lo + rnd() * (hi - lo)) * K; c.fillStyle = pick(colors); for (const o of [0, -CW, CW]) { c.beginPath(); c.arc(x + o, Y(0), r, 0, 7); c.fill(); } } };
  const windows = (x, w, h, color, sx = 1.5, sy = 2, p = .75) => { c.fillStyle = color; for (let a = .7; a < w - 1; a += sx) for (let b = 1.6; b < h - 1; b += sy) if (rnd() < p) c.fillRect(x + a * K, Y(b + 1), .7 * K, .95 * K); };
  const sea = (top, deep, light) => { const g = c.createLinearGradient(0, Y(top), 0, CH); g.addColorStop(0, deep); g.addColorStop(1, light); c.fillStyle = g; c.fillRect(0, Y(top), CW, CH); c.fillStyle = 'rgba(255,255,255,.55)'; for (let i = 0; i < 260; i++) c.fillRect(rnd() * CW, Y(rnd() * top), 8 + rnd() * 26, 1.5); };
  const house = (x, w, h, wall, roof) => { box(x, w, h, wall); c.fillStyle = roof; c.beginPath(); c.moveTo(x - .7 * K, Y(h)); c.lineTo(x + w * K * .22, Y(h + 2.4)); c.lineTo(x + w * K * .78, Y(h + 2.4)); c.lineTo(x + (w + .7) * K, Y(h)); c.fill(); windows(x, w, h, '#ffe3a0', 2, 2.4, .7); };
  return {
    field: () => { ridge(hills(11, 4, 3, 1), '#a9bfcf'); ridge(hills(7, 3, 5, 2), '#8fb39a'); ridge(hills(3.4, 1.4, 7, 4), '#86a966'); for (let i = 0; i < 9; i++) house(120 + i * 455 + rnd() * 160, 6 + rnd() * 5, 3, '#f3e7d3', pick(['#c65f45', '#a94f3d', '#6d7f94'])); bush(240, 1.2, 3.4, ['#5d8a4b', '#6b9853', '#4f7c46']); },
    home: () => { ridge(hills(12, 4, 2, 2), '#a8b6cf'); ridge(hills(7.5, 2, 4, 1), '#8ba79a'); for (let i = 0; i < 74; i++) house(i * CW / 74 + rnd() * 14, 5 + rnd() * 3.4, 3 + rnd() * 3.6, pick(['#f4ead9', '#e6dccb', '#efe0c4', '#d8dde2']), pick(['#5c6f8a', '#a9574a', '#7a6254', '#4d6f73']));
      box(1500, 1, 13, '#8d98a5'); c.fillStyle = '#e9eef2'; c.beginPath(); c.ellipse(1506, Y(15), 3.6 * K, 2.8 * K, 0, 0, 7); c.fill(); c.strokeStyle = '#5a5f6c'; for (let i = 0; i < 16; i++) { const x = i * 256 + 40; c.lineWidth = 4; c.beginPath(); c.moveTo(x, CH); c.lineTo(x, Y(12)); c.moveTo(x - 16, Y(11)); c.lineTo(x + 16, Y(11)); c.stroke(); c.lineWidth = 1.4; for (const s of [-14, 14]) { c.beginPath(); c.moveTo(x + s, Y(11)); c.quadraticCurveTo(x + 128 + s, Y(8.6), x + 256 + s, Y(11)); c.stroke(); } } bush(120, 1, 2.2, ['#6b9853', '#5d8a4b']); },
    hill: () => { ridge(hills(9, 4, 3, 2), '#a8bdd4'); sea(5.6, '#3f8fc4', '#a9d8e4'); for (let i = 0; i < 150; i++) { const x = i * CW / 150 + rnd() * 12, y = 1.2 + rnd() * 1.6; box(x, 1.5 + rnd() * 1.6, 1 + rnd() * 1.5, pick(['#fff3df', '#f0dfc4', '#ffffff', '#e2c3ac', '#d9a08a']), y); } ridge(hills(2.0, .5, 9, 1), '#7fa85c'); bush(170, .8, 2.2, ['#5d8a4b', '#6b9853', '#4f7c46']); },
    city: () => { for (const [n, lo, hi, cols, lit, p] of [[90, 16, 36, ['#a5b4cf', '#b3bdd3', '#9aaccb'], 'rgba(255,240,205,.35)', .5], [80, 9, 26, ['#7488ab', '#8292b0', '#66799c'], 'rgba(255,226,160,.75)', .55], [70, 5, 13, ['#566a8c', '#62708a', '#4c5f80'], '#ffe0a0', .6]]) for (let i = 0; i < n; i++) { const w = 5 + rnd() * 6, h = lo + rnd() * rnd() * (hi - lo) + (rnd() < .12 ? 5 : 0), x = i * CW / n; box(x, w, h, pick(cols)); if (rnd() < .2) box(x + w * K * .45, .5, h + 4, '#8292b0'); windows(x, w, h, lit, 1.5, 2, p); } },
    altitude: () => {
      // 峰ごとに1つの山。日の当たる面と陰の面、上の雪を塗る
      const mount = (x, w, h, lit, dark, snow) => { for (const o of [0, -CW, CW]) { const X_ = v => (x + o) + v * K, top = [X_(0), Y(h)], ridge_ = [[.10, .80], [-.06, .58], [.12, .34], [.02, 0]], zig = s => Array.from({ length: 6 }, (_, i) => { const t = (i + 1) / 6; return [X_(s * w * t * (1 + (i % 2 ? .05 : -.05))), Y(h * (1 - t) + (i % 2 ? .5 : -.4))]; });
        const fill = (color, pts) => { c.fillStyle = color; c.beginPath(); pts.forEach(([p, q], i) => i ? c.lineTo(p, q) : c.moveTo(p, q)); c.fill(); }, spine = ridge_.map(([p, q]) => [X_(p * w), Y(h * q)]);
        fill(lit, [top, ...zig(1), [X_(w), CH], ...spine.slice().reverse()]); fill(dark, [top, ...zig(-1), [X_(-w), CH], ...spine.slice().reverse()]);
        if (snow) { const line = [[-.42, .60], [-.30, .70], [-.22, .56], [-.12, .69], [-.03, .52], [.08, .66], [.17, .55], [.25, .68], [.34, .57], [.40, .62]].map(([p, q]) => [X_(p * w), Y(h * q)]); c.save(); c.beginPath(); [top, ...zig(1), [X_(w), CH], [X_(-w), CH], ...zig(-1).reverse()].forEach(([p, q], i) => i ? c.lineTo(p, q) : c.moveTo(p, q)); c.clip(); fill('#ffffff', [top, [X_(.6 * w), Y(h * .5)], ...line.slice().reverse(), [X_(-.6 * w), Y(h * .5)]]); fill('rgba(120,154,214,.55)', [top, ...spine.slice(0, 2), ...line.slice(0, 5).reverse(), [X_(-.6 * w), Y(h * .5)]]); c.restore(); } } };
      for (let i = 0; i < 9; i++) mount(i * CW / 9 + rnd() * 160, 26 + rnd() * 10, 24 + rnd() * 9, '#a9c0de', '#86a1cb', true); for (let i = 0; i < 13; i++) mount(i * CW / 13 + rnd() * 150, 20 + rnd() * 8, 12 + rnd() * 6, '#7f9fb4', '#66889f', false);
      ridge(hills(6.5, 2.5, 6, 1), '#6a9a78'); for (let i = 0; i < 420; i++) { const x = rnd() * CW, h = 3 + rnd() * 4; c.fillStyle = pick(['#3f7355', '#4a7f5c', '#356549']); c.beginPath(); c.moveTo(x - 1.3 * K, Y(0)); c.lineTo(x, Y(h)); c.lineTo(x + 1.3 * K, Y(0)); c.fill(); } },
    heat: () => { ridge(hills(9, 5, 3, 1), '#a9d3e6'); sea(5, '#1f93cf', '#7fe0e4'); for (let i = 0; i < 30; i++) { const x = i * CW / 30 + rnd() * 50, w = 5 + rnd() * 8, h = 7 + rnd() * rnd() * 22; box(x, w, h, pick(['#fffaf0', '#fdebd0', '#ffffff', '#f7d9c4'])); c.fillStyle = 'rgba(70,120,160,.55)'; for (let b = 2; b < h - 1; b += 2.2) c.fillRect(x + .6 * K, Y(b + 1), (w - 1.2) * K, .8 * K); } c.fillStyle = '#e9d6a4'; c.fillRect(0, Y(1), CW, CH); },
    wind: () => { ridge(hills(9, 3, 4, 3), '#b4c6cc'); sea(5.4, '#5f94aa', '#a9c8c8'); for (let i = 0; i < 9; i++) { const x = 180 + i * 455, h = 24 + (i % 3) * 4, a0 = i * .7; c.fillStyle = c.strokeStyle = '#f6f8f8'; c.beginPath(); c.moveTo(x - 5, CH); c.lineTo(x - 2, Y(h)); c.lineTo(x + 2, Y(h)); c.lineTo(x + 5, CH); c.fill(); c.lineWidth = 4; for (let k = 0; k < 3; k++) { const a = a0 + k * PI2 / 3; c.beginPath(); c.moveTo(x, Y(h)); c.lineTo(x + Math.cos(a) * 9 * K, Y(h) + Math.sin(a) * 9 * K); c.stroke(); } }
      ridge(hills(3.6, 1.9, 9, 1), '#dcc796'); ridge(hills(1.6, 1.2, 13, 4), '#cdb581'); c.strokeStyle = '#a79a5e'; c.lineWidth = 1.5; for (let i = 0; i < 1500; i++) { const x = rnd() * CW, y = Y(rnd() * 2.4 - 1); c.beginPath(); c.moveTo(x, y); c.quadraticCurveTo(x + 4, y - 10, x + 13, y - 12); c.stroke(); } },
    indoor: () => { c.fillStyle = '#232c49'; c.fillRect(0, 0, CW, CH); for (let i = 0; i < 64; i++) { const x = i * 64; c.fillStyle = i % 2 ? '#29345a' : '#212a46'; c.fillRect(x, 0, 64, CH); c.fillStyle = '#3a4a78'; c.fillRect(x, 0, 6, CH); } c.fillStyle = '#4c5f92'; c.fillRect(0, Y(16), CW, 6); c.fillRect(0, Y(28), CW, 6); for (let i = 0; i < 64; i++) { const x = i * 64 + 34, g = c.createRadialGradient(x, Y(22), 2, x, Y(22), 60); g.addColorStop(0, 'rgba(255,244,214,.95)'); g.addColorStop(.12, 'rgba(255,240,200,.45)'); g.addColorStop(1, 'rgba(255,240,200,0)'); c.fillStyle = g; c.fillRect(x - 60, Y(28), 120, 12 * K); } },
    paint(name, ctx) { c = ctx; seed = 3; c.clearRect(0, 0, CW, CH); this[name](); },
  };
})();

const lump = (r, x, y, z) => new THREE.IcosahedronGeometry(r, 1).translate(x, y, z), pole = (a, b, h) => new THREE.CylinderGeometry(a, b, h, 6).translate(0, h / 2, 0);
function palmLeaves() {
  const all = [];
  for (let i = 0; i < 10; i++) { const g = new THREE.PlaneGeometry(.95, 4.2, 2, 6).translate(0, 2.1, 0), p = g.attributes.position, up = .55 + (i % 3) * .22; for (let k = 0; k < p.count; k++) { const s = p.getY(k), x = p.getX(k) * Math.sin(Math.min(1, s / 4.2 * 1.12 + .08) * Math.PI) ** .6; p.setXYZ(k, x, s * up - s * s * .21 - Math.abs(x) * .4, s * .92); } g.computeVertexNormals(); all.push(g.rotateY(i * PI2 / 10 + (i % 2) * .2)); }
  return mergeGeometries(all).translate(.9, 9, 0);
}
export const TREES = {
  palm: () => { const t = pole(.16, .3, 9), p = t.attributes.position; for (let i = 0; i < p.count; i++) p.setX(i, p.getX(i) + (p.getY(i) / 9) ** 2 * .9); return [[t, 0xa9845c], [palmLeaves(), 0x3f9a4c]]; },
  pine: () => [[pole(.22, .3, 2), 0x7a5a44], [mergeGeometries([[2.3, 4.2, 3.2], [1.8, 3.8, 5.4], [1.2, 3.2, 7.5]].map(([r, h, y]) => new THREE.ConeGeometry(r, h, 8).translate(0, y, 0))), 0x3c7a56]],
  round: () => [[pole(.2, .28, 2.6), 0x7d5b45], [mergeGeometries([lump(1.9, 0, 4.2, 0), lump(1.4, 1.2, 3.6, .3), lump(1.3, -1.2, 3.8, -.2), lump(1.2, .2, 5.6, .2)]), 0x5f9a4a]],
};
const puff = () => { const c = document.createElement('canvas'); c.width = c.height = 64; const x = c.getContext('2d'), g = x.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,.9)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); return new THREE.CanvasTexture(c); };

export function buildLand(scene) {
  let far, tex, plain, sand; const trees = {};
  let now = '', planted = '', grit = false;
  function plant(kind, size) {
    const set = trees[kind] ??= TREES[kind]().map(([g, color]) => { const m = new THREE.InstancedMesh(g, cel(color, { rim: .2, side: THREE.DoubleSide }), 46); scene.add(m); return m; });
    seed = 21; const M = new THREE.Matrix4(), small = size === 0, home = size > 2;
    for (let i = 0; i < 46; i++) {
      // 奥に多く、両わきに少し。小さな会場では、すぐ外まで木がある
      const side = i % 5 === 4, s = i % 2 ? -1 : 1, x = side ? s * ((small ? 17 : 28) + rnd() * 16) : (rnd() - .5) * (small ? 62 : 96), z = side ? rnd() * 60 - 26 : (small ? 27 : 42) + rnd() * (small ? 34 : 22), k = (home ? .5 : 1) * { round: .62, pine: .62, palm: .85 }[kind] + rnd() * .4;
      M.makeRotationY(rnd() * PI2).scale(V(k, k * (.9 + rnd() * .25), k)).setPosition(x, -.05, z); for (const m of set) m.setMatrixAt(i, M);
    }
    for (const m of set) { m.instanceMatrix.needsUpdate = true; m.computeBoundingSphere(); }
  }
  function setup() {
    const cv = document.createElement('canvas'); cv.width = CW; cv.height = CH; tex = new THREE.CanvasTexture(cv); tex.colorSpace = THREE.SRGBColorSpace; tex.wrapS = THREE.RepeatWrapping; tex.repeat.x = 2; tex.anisotropy = 4;
    far = new THREE.Mesh(new THREE.CylinderGeometry(R, R, HIGH, 72, 1, true).translate(0, HIGH / 2 - SINK, 0), new THREE.MeshBasicMaterial({ map: tex, side: THREE.BackSide, transparent: true, depthWrite: false, fog: false })); far.renderOrder = -7; scene.add(far);
    plain = new THREE.Mesh(new THREE.CircleGeometry(R + 2, 48), cel(0xffffff, { rim: 0 })); plain.rotation.x = -Math.PI / 2; plain.position.y = -.06; scene.add(plain);
  }
  return {
    get back() { return far ? [far, plain] : []; },
    dress(name, size, leaf) {
      const l = LANDS[name], on = name !== '';
      if (on && !far) setup();
      if (far) { far.visible = on; plain.visible = on && name !== 'indoor'; }
      if (on && now !== name) { DRAW.paint(name, tex.image.getContext('2d')); tex.needsUpdate = true; now = name; if (l.ground) plain.material.color.set(l.ground); }
      for (const [k, set] of Object.entries(trees)) for (const m of set) m.visible = k === l.tree;
      if (l.tree && planted !== l.tree + size) { plant(l.tree, size); planted = l.tree + size; for (const m of trees[l.tree]) m.visible = true; }
      if (l.tree === 'round') trees.round[1].material.color.set(leaf ?? 0x5f9a4a);
      grit = !!l.sand; if (grit && !sand) { const map = puff(); sand = Array.from({ length: 44 }, () => { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map, color: 0xf0dcae, transparent: true, depthWrite: false })); s.position.set(Math.random() * 44 - 22, .15 + Math.random() ** 2 * 1.6, Math.random() * 44 - 20); s.scale.set(2 + Math.random() * 3.4, .22 + Math.random() * .4, 1); s.userData = { v: 6 + Math.random() * 6, o: .10 + Math.random() * .2 }; scene.add(s); return s; }); }
      if (sand) for (const s of sand) s.visible = grit;
    },
    tint(color) { far?.material.color.set(color); },
    // 砂は横へ流れる。強くなったり弱くなったりする
    update(t, dt) { if (!grit) return; const gust = .45 + .55 * Math.max(0, Math.sin(t * .7) * .6 + Math.sin(t * .23 + 1) * .5); for (const s of sand) { s.position.x += s.userData.v * dt * (.6 + gust); if (s.position.x > 22) s.position.x -= 44; s.material.opacity = s.userData.o * gust * Math.min(1, (22 - Math.abs(s.position.x)) / 5); } },
  };
}
