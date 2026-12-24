// コート・観客席・球。手前が -z（自分）、奥が +z（相手）。長さは m、線の位置は実際のコートと同じ。
import * as THREE from 'three';
import { toon, ink } from './player.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
export const W = 4.115, D = 4.115 + 1.37, L = 11.885, S = 6.4;

function paint(w, h, f) { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; }
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const pick = a => a[Math.floor(rnd() * a.length)];

export function buildCourt(scene) {
  scene.background = new THREE.Color(0x8cc4ea); scene.fog = new THREE.Fog(0xb9dcf2, 46, 120);
  const sky = new THREE.HemisphereLight(0xf2f8ff, 0x7f9fb8, 1.55); scene.add(sky);
  const sun = new THREE.DirectionalLight(0xfff3dc, 2.5); sun.position.set(9, 17, -9); sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048); Object.assign(sun.shadow.camera, { left: -11, right: 11, top: 17, bottom: -17, near: 1, far: 50 }); sun.shadow.bias = -.0006; sun.shadow.normalBias = .03; scene.add(sun);
  const flat = (w, h, color, x, y, z) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), toon(color)); m.rotation.x = -Math.PI / 2; m.position.set(x, y, z); m.receiveShadow = true; scene.add(m); return m; };
  const outer = flat(60, 80, 0x1f5688, 0, -.01, 0), inner = flat(D * 2, L * 2, 0x3f8fcb, 0, 0, 0), walls = toon(0x173f66), clouds = [];
  const line = (w, h, x, z) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: 0xffffff })); m.rotation.x = -Math.PI / 2; m.position.set(x, .006, z); scene.add(m); };
  for (const s of [-1, 1]) { line(.07, L * 2, s * W, 0); line(.07, L * 2, s * D, 0); line(D * 2 + .07, .12, 0, s * L); line(W * 2, .07, 0, s * S); line(.07, .25, 0, s * (L - .12)); }
  line(.07, S * 2, 0, 0);
  // ネット
  const net = paint(512, 64, (c, w, h) => { c.fillStyle = 'rgba(16,30,42,.28)'; c.fillRect(0, 0, w, h); c.strokeStyle = 'rgba(14,26,38,.95)'; c.lineWidth = 1.4; for (let i = 0; i < w; i += 6) { c.beginPath(); c.moveTo(i, 0); c.lineTo(i, h); c.stroke(); } for (let i = 0; i < h; i += 6) { c.beginPath(); c.moveTo(0, i); c.lineTo(w, i); c.stroke(); } });
  net.wrapS = THREE.RepeatWrapping; net.repeat.x = 3;
  const n = new THREE.Mesh(new THREE.PlaneGeometry(D * 2 + 1.8, .92), new THREE.MeshBasicMaterial({ map: net, transparent: true, side: THREE.DoubleSide })); n.position.y = .46; scene.add(n);
  const box = (w, h, d, color, x, y, z, shadow = true) => { const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), toon(color)); m.position.set(x, y, z); m.castShadow = shadow; m.receiveShadow = true; scene.add(m); return m; };
  box(D * 2 + 1.8, .07, .03, 0xffffff, 0, .93, 0); box(.06, .92, .02, 0xffffff, 0, .46, 0);
  for (const s of [-1, 1]) box(.09, 1.07, .09, 0x24384a, s * (D + .92), .53, 0);
  // 壁と観客席。客は1段ずつの帯に描く
  const shirts = ['#f6f2e8', '#e4574a', '#f3b63f', '#4f8fd0', '#e9e4dc', '#3f5b86', '#f08a5d', '#fff', '#7fb069', '#d9a5b3', '#8a93a6'], skins = ['#f0c6a0', '#e2ac83', '#b97a52', '#f6d3b3', '#7d5138'], hairs = ['#2a2024', '#4b3328', '#1c1c22', '#8a5c34', '#c9a25e'];
  const crowd = () => paint(2048, 128, (c, w, h) => {
    c.clearRect(0, 0, w, h);
    for (let x = 14; x < w; x += 33) {
      if (rnd() < .07) continue; const y = 40 + rnd() * 9, X = x + rnd() * 7;
      c.lineWidth = 3; c.strokeStyle = 'rgba(26,32,44,.75)';
      const arms = rnd() < .2; const col = pick(shirts), sk = pick(skins);
      if (arms) { c.strokeStyle = sk; c.lineWidth = 6; c.beginPath(); c.moveTo(X - 10, y + 24); c.lineTo(X - 15, y - 12); c.moveTo(X + 10, y + 24); c.lineTo(X + 14, y - 10); c.stroke(); c.lineWidth = 3; c.strokeStyle = 'rgba(26,32,44,.75)'; }
      c.fillStyle = col; c.beginPath(); c.moveTo(X - 15, h); c.lineTo(X - 14, y + 26); c.quadraticCurveTo(X, y + 12, X + 14, y + 26); c.lineTo(X + 15, h); c.closePath(); c.fill(); c.stroke();
      c.fillStyle = sk; c.beginPath(); c.arc(X, y + 6, 10, 0, 7); c.fill(); c.stroke();
      c.fillStyle = pick(hairs); c.beginPath(); c.arc(X, y + 3, 10.5, Math.PI * .98, Math.PI * 2.02); c.quadraticCurveTo(X, y - 3, X - 10, y + 4); c.fill();
    }
  });
  const rows = []; const bands = [crowd(), crowd(), crowd()];
  function stand(len, place, n) {
    const g = new THREE.Group(); place(g); scene.add(g);
    const wall = new THREE.Mesh(new THREE.PlaneGeometry(len, 1.7), walls); wall.position.y = .85; g.add(wall);
    const cap = new THREE.Mesh(new THREE.BoxGeometry(len, .1, .3), toon(0xf4f7fa)); cap.position.set(0, 1.74, 0); g.add(cap);
    for (let i = 0; i < n; i++) {
      const up = 1.7 + i * .56, back = -.55 - i * .82;
      const s = new THREE.Mesh(new THREE.BoxGeometry(len, .56, .84), toon(i % 2 ? 0x9fb4c6 : 0x8ea6bb)); s.position.set(0, up - .14, back); g.add(s);
      const t = bands[i % 3].clone(); t.wrapS = THREE.RepeatWrapping; t.repeat.x = len / 36; t.offset.x = i * .377; t.needsUpdate = true;
      const m = new THREE.Mesh(new THREE.PlaneGeometry(len, 1.12), new THREE.MeshBasicMaterial({ map: t, transparent: true, alphaTest: .35, color: new THREE.Color().setScalar(1 - .018 * i) }));
      m.position.set(0, up + .52, back + .2); g.add(m); rows.push([m, up + .52, i * 1.7]);
    }
    const roof = new THREE.Mesh(new THREE.BoxGeometry(len + 2, .5, 7), toon(0xe9f0f6)); roof.position.set(0, 1.7 + n * .56 + 4.2, -n * .82 + 1); roof.rotation.x = .12; g.add(roof);
    for (let i = -2; i <= 2; i++) { const p = new THREE.Mesh(new THREE.BoxGeometry(.3, 5, .3), toon(0xc7d5e2)); p.position.set(i * len / 5, 1.7 + n * .56 + 2, -n * .82 - .6); g.add(p); }
  }
  stand(34, g => { g.position.set(0, 0, 19.5); g.rotation.y = Math.PI; }, 13);
  stand(44, g => { g.position.set(-11.5, 0, 0); g.rotation.y = Math.PI / 2; }, 10);
  stand(44, g => { g.position.set(11.5, 0, 0); g.rotation.y = -Math.PI / 2; }, 10);
  stand(34, g => { g.position.set(0, 0, -27); }, 10);
  // 審判台
  for (const x of [-.3, .3]) for (const z of [-.3, .3]) box(.06, 1.9, .06, 0x2b4b69, -7 + x, .95, z);
  box(.8, .08, .8, 0x2b4b69, -7, 1.9, 0); box(.5, .6, .4, 0xf4f1e6, -7, 2.3, 0); const head = new THREE.Mesh(new THREE.SphereGeometry(.14, 14, 12), toon(0xe2ac83)); head.position.set(-7, 2.78, 0); scene.add(head);
  // 雲
  const cloud = paint(512, 256, (c, w, h) => { for (let i = 0; i < 26; i++) { const x = 90 + rnd() * 330, y = 150 - Math.sin((x - 90) / 330 * Math.PI) * 70 * rnd(), r = 24 + rnd() * 40; c.fillStyle = i < 9 ? '#d7e8f5' : '#fff'; c.beginPath(); c.arc(x, y + (i < 9 ? 14 : 0), r, 0, 7); c.fill(); } });
  for (const [x, y, z, s] of [[-26, 30, 78, 34], [22, 38, 84, 40], [4, 24, 90, 30]]) { const m = new THREE.Mesh(new THREE.PlaneGeometry(s, s / 2), new THREE.MeshBasicMaterial({ map: cloud, transparent: true, fog: false })); m.position.set(x, y, z); m.rotation.y = Math.PI; scene.add(m); clouds.push(m); }
  let cheer = 0;
  // 土地に合わせて色を替える
  const LOOK = { hard: [0x3f8fcb, 0x1f5688, 0x173f66], clay: [0xcc6a3f, 0xa84e2c, 0x22503f], grass: [0x74ad4e, 0x4d8a38, 0x1f4a33] };
  const dress = (surface, indoor) => {
    const [a, b, c] = LOOK[surface]; inner.material.color.set(a); outer.material.color.set(b); walls.color.set(c);
    scene.background.set(indoor ? 0x1b2338 : 0x8cc4ea); scene.fog.color.set(indoor ? 0x1b2338 : 0xb9dcf2);
    scene.fog.near = indoor ? 26 : 46; scene.fog.far = indoor ? 70 : 120; sky.intensity = indoor ? 1.15 : 1.55; clouds.forEach(m => { m.visible = !indoor; });
  };
  return { dress, cheer: v => { cheer = Math.max(cheer, v); }, update(t, dt) { cheer = Math.max(0, cheer - dt * .4); for (const [m, y, k] of rows) m.position.y = y + Math.abs(Math.sin(t * 9 + k)) * .17 * cheer + Math.sin(t * 1.3 + k) * .012; } };
}

// 球と尾。通り道は「打つ→弾む→相手のラケット」の2つの弧
export class Ball {
  constructor(scene) {
    this.m = new THREE.Group(); const g = new THREE.SphereGeometry(.062, 16, 12);
    this.m.add(new THREE.Mesh(g, toon(0xe4f531)), new THREE.Mesh(g, ink(.012))); this.m.children[0].castShadow = true; scene.add(this.m);
    this.tail = Array.from({ length: 22 }, (_, i) => { const s = new THREE.Mesh(new THREE.SphereGeometry(.058, 8, 6), new THREE.MeshBasicMaterial({ color: 0xf6ff8a, transparent: true, opacity: .5 * (1 - i / 22), depthWrite: false })); s.scale.setScalar(1 - i / 26); scene.add(s); return s; });
    this.shade = new THREE.Mesh(new THREE.CircleGeometry(.09, 16), new THREE.MeshBasicMaterial({ color: 0x0b2238, transparent: true, opacity: .45 })); this.shade.rotation.x = -Math.PI / 2; scene.add(this.shade);
    this.hot = 0; this.puffs = [];
    this.scene = scene; this.path = null; this.hist = []; this.m.visible = this.shade.visible = false;
  }
  // a から b で弾み（h は途中の一番高い所の上乗せ）、c へ
  // air なら b で弾ませない
  fly(t0, a, b, t1, c, t2, h1, h2 = .55, air = false) { this.path = { t0, a, b, t1, c, t2, h1, h2, air }; this.bounced = false; this.m.visible = this.shade.visible = true; }
  at(t) {
    const p = this.path, arc = (a, b, u, h) => a.clone().lerp(b, u).setY(a.y + (b.y - a.y) * u + 4 * h * u * (1 - u));
    if (t < p.t1) return arc(p.a, p.b, Math.max(0, (t - p.t0) / (p.t1 - p.t0)), p.h1);
    return arc(p.b, p.c, Math.min(1.6, (t - p.t1) / (p.t2 - p.t1)), p.h2);
  }
  hold(v) { this.path = null; this.m.visible = this.shade.visible = true; this.m.position.copy(v); }
  hide() { this.path = null; this.m.visible = this.shade.visible = false; this.hist = []; }
  update(t, dt) {
    if (this.path) { const p = this.at(t); p.y = Math.max(.06, p.y); this.m.position.copy(p); if (!this.bounced && t >= this.path.t1) { this.bounced = true; if (!this.path.air) this.puff(this.path.b); } }
    this.shade.position.set(this.m.position.x, .012, this.m.position.z);
    if (this.path) { for (let k = 0; k < 22; k++) { const u = t - k * .012; const s = this.tail[k]; s.visible = u > this.path.t0; if (s.visible) { const q = this.at(u); q.y = Math.max(.06, q.y); s.position.copy(q); } s.material.color.set(this.hot ? 0xffb02e : 0xf6ff8a); s.material.opacity = (this.hot ? .8 : .5) * (1 - k / 22); s.scale.setScalar((this.hot ? 1.7 : 1) * (1 - k / 26)); } }
    else this.tail.forEach(s => s.visible = false);
    this.puffs = this.puffs.filter(p => { p.k += dt * 2.6; p.m.scale.setScalar(.3 + p.k * 1.5); p.m.material.opacity = .75 * (1 - p.k); if (p.k >= 1) { this.scene.remove(p.m); return false; } return true; });
  }
  puff(v) { const m = new THREE.Mesh(new THREE.RingGeometry(.12, .24, 24), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, depthWrite: false })); m.rotation.x = -Math.PI / 2; m.position.set(v.x, .015, v.z); this.scene.add(m); this.puffs.push({ m, k: 0 }); }
}

// 狙いを見せる弧と着地の輪
export class Aim {
  constructor(scene) {
    this.g = new THREE.Group(); scene.add(this.g); this.g.visible = false;
    this.dots = Array.from({ length: 26 }, () => { const m = new THREE.Mesh(new THREE.SphereGeometry(.06, 8, 6), new THREE.MeshBasicMaterial({ color: 0xffe14d, transparent: true, opacity: .95 })); this.g.add(m); return m; });
    this.ring = new THREE.Mesh(new THREE.RingGeometry(.62, .8, 40), new THREE.MeshBasicMaterial({ color: 0xffe14d, transparent: true })); this.fill = new THREE.Mesh(new THREE.CircleGeometry(.62, 40), new THREE.MeshBasicMaterial({ color: 0xffe14d, transparent: true, opacity: .32 }));
    for (const m of [this.ring, this.fill]) { m.rotation.x = -Math.PI / 2; this.g.add(m); }
  }
  show(a, b, h) { this.a = a.clone(); this.b = b.clone(); this.h = h; this.g.visible = true; }
  hide() { this.g.visible = false; }
  update(t) {
    if (!this.g.visible) return;
    this.dots.forEach((m, i) => { const u = ((i + (t * 3) % 1) / this.dots.length); m.position.copy(this.a).lerp(this.b, u); m.position.y = this.a.y + (0.05 - this.a.y) * u + 4 * this.h * u * (1 - u); });
    for (const m of [this.ring, this.fill]) { m.position.set(this.b.x, .02, this.b.z); m.scale.setScalar(1 + .1 * Math.sin(t * 6)); }
  }
}
