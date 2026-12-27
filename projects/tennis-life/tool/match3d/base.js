// 本拠地の景色。お金で変わる3つ（古い町のコート・クラブ・自分のコート）と、直した町のコート。季節で空と木の色が変わる。
import * as THREE from 'three';
import { cel } from './look.js';
import { people } from './crowd.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);

// 季節の空と光。LANDS の上に重ねる。leaf は木の葉
export const SEASONS = {
  opening: { top: 0x3f7cc8, mid: 0xa9cfec, low: 0xf6ede0, lit: [1.07, 1.03, .98], shade: [.58, .61, .86], rim: [1, .92, .9], haze: 0xe4e9f0, glow: .6, dusk: .8, cloud: .6, leaf: 0x93a377 },
  clay: { top: 0x4a95dc, mid: 0xb2dff2, low: 0xfff0cf, lit: [1.12, 1.06, .93], shade: [.6, .6, .82], rim: [1.1, .9, .55], haze: 0xf3ecd6, glow: .7, dusk: .7, cloud: .85, leaf: 0x86c257 },
  grass: { top: 0x64a6dc, mid: 0xc6e5f0, low: 0xf4f7e6, lit: [1.10, 1.08, .98], shade: [.6, .64, .82], rim: [.95, .98, .8], haze: 0xe9f1e6, glow: .3, dusk: .3, dir: [11, 12, -5], cloud: .5, flap: .3, leaf: 0x55a050 },
  summer: { top: 0x1566cf, mid: 0x55b1ee, low: 0xdcf3f8, lit: [1.22, 1.15, .98], shade: [.54, .56, .84], rim: [1.2, 1.05, .7], haze: 0xeef3e6, glow: .3, dusk: 0, dir: [6, 14, -5], cloud: 1, leaf: 0x3f8a42 },
  indoor: { top: 0x5468b0, mid: 0xd0a4ae, low: 0xffbd7a, lit: [1.14, .95, .76], shade: [.57, .5, .78], rim: [1.25, .75, .35], haze: 0xf0c6a0, glow: .75, dusk: 1, cloud: .9, leaf: 0xe0923a },
};
// 4大大会の前。日が落ちかけて、風が止まる
export const EVE = { top: 0x1f3672, mid: 0x5f6cab, low: 0xe39a86, haze: 0xb99aae, lit: [.96, .84, .80], shade: [.45, .44, .72], rim: [1.3, .78, .42], glow: .55, dusk: 1, dir: [15, 8.6, -5], cloud: .45, flap: .15 };

// ナイターと、雨の中断。LANDS と季節の上に重ねる。far は遠くの景色に掛ける色
export const NIGHT = { top: 0x0a1130, mid: 0x18264f, low: 0x3a4379, haze: 0x1d2850, lit: [1.13, 1.13, 1.16], shade: [.42, .47, .74], rim: [.9, 1.05, 1.4], glow: 0, dusk: 0, dir: [9, 15, -7], cloud: 0, flap: .3, far: 0x4a5690 };
export const RAIN = { top: 0x67758a, mid: 0x8c99a8, low: 0xb2bcc5, haze: 0xa0abb6, lit: [.84, .88, .94], shade: [.58, .62, .73], rim: [.5, .55, .65], glow: 0, dusk: 0, cloud: .3, flap: 1.6, far: 0x9aa6b2 };

export function buildBase(kind, set, { add, box, paint }) {
  const put = m => { set.g.add(m); return m; }, b = (w, h, d, color, x, y, z, line = 0) => put(box(w, h, d, color, x, y, z, line)), a = (geo, color, x, y, z, line = 0) => put(add(geo, typeof color === 'number' ? cel(color) : color, x, y, z, line));
  const post = (h, r = .05) => new THREE.CylinderGeometry(r, r, h, 8), XS = 9.4, ZN = 19.5, ZS = -19.5;
  // 金網
  const mesh = (color, p) => { const t = paint(64, 64, c => { c.strokeStyle = color; c.lineWidth = 3.4; for (const [x0, y0, x1, y1] of [[0, 32, 32, 0], [32, 0, 64, 32], [64, 32, 32, 64], [32, 64, 0, 32]]) { c.beginPath(); c.moveTo(x0, y0); c.lineTo(x1, y1); c.stroke(); } }); t.wrapS = t.wrapT = THREE.RepeatWrapping; return new THREE.MeshBasicMaterial({ map: t, transparent: true, side: THREE.DoubleSide, depthWrite: false, opacity: p }); };
  function fence(h, color, pole, p = .8, sheet = 0) {
    const m = mesh(color, p);
    for (const [len, x, z, ry] of [[XS * 2, 0, ZN, 0], [XS * 2, 0, ZS, 0], [ZN - ZS, -XS, 0, Math.PI / 2], [ZN - ZS, XS, 0, Math.PI / 2]]) {
      const g = new THREE.PlaneGeometry(len, h), uv = g.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * len / .34, uv.getY(i) * h / .34);
      const f = new THREE.Mesh(g, m); f.position.set(x, h / 2, z); f.rotation.y = ry; put(f); for (const y of [h, .1]) { const r = a(post(len, .035).rotateZ(Math.PI / 2), pole, x, y, z); r.rotation.y = ry; }
      if (sheet) { const s = b(len, 1.7, .03, sheet, x, 1.0, z); s.rotation.y = ry; }
      for (let i = 0, n = Math.round(len / 3.2); i <= n; i++) { const d = (i / n - .5) * len; a(post(h + .1), pole, x + Math.cos(ry) * d, h / 2, z - Math.sin(ry) * d); }
    }
  }
  const lamp = (x, z, h, on = 0xfff3d0) => { a(post(h, .07), 0x5b6774, x, h / 2, z); b(.9, .09, .4, 0x5b6774, x - Math.sign(x) * .35, h, z); const l = new THREE.Mesh(new THREE.PlaneGeometry(.75, .3).rotateX(Math.PI / 2), new THREE.MeshBasicMaterial({ color: on })); l.position.set(x - Math.sign(x) * .35, h - .06, z); put(l); };
  const bench = (x, z, color) => { for (const y of [.45, .75]) b(.42 - (y > .5 ? .36 : 0), y > .5 ? .26 : .06, 1.8, color, x + (y > .5 ? Math.sign(x) * .2 : 0), y, z, .8); for (const d of [-.7, .7]) b(.36, .42, .06, 0x5b6774, x, .21, z + d); };
  const roof = (w, d, h, color, x, y, z) => { const s = new THREE.Shape([new THREE.Vector2(-w / 2, 0), new THREE.Vector2(w / 2, 0), new THREE.Vector2(0, h)]); a(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false }).translate(0, 0, -d / 2), color, x, y, z, 1); };
  const pane = (w, h, x, y, z, color = 0xffe9b0) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h).rotateY(Math.PI), new THREE.MeshBasicMaterial({ color })); m.position.set(x, y, z); put(m); };
  const tufts = (n, color) => { const g = new THREE.ConeGeometry(.05, .26, 4).translate(0, .13, 0), m = new THREE.InstancedMesh(g, cel(color, { rim: 0 }), n), M = new THREE.Matrix4(); for (let i = 0; i < n; i++) { const u = (i * .618) % 1, side = i % 4, d = ((i * 7919) % 100) / 100, x = side < 2 ? (u - .5) * XS * 2 : (side === 2 ? -1 : 1) * (XS - .1 - d * .5), z = side < 2 ? (side ? ZN - .1 - d * .5 : ZS + .1 + d * .5) : (u - .5) * 38, k = .6 + d; m.setMatrixAt(i, M.makeRotationY(i).scale(V(k, k * 1.2, k)).setPosition(x, 0, z)); } put(m); };

  if (kind === 'town') {
    // 打ち壁。線はかすれ、球の跡だらけ
    const face = paint(1024, 384, (c, w, h) => { c.fillStyle = '#b9b3a6'; c.fillRect(0, 0, w, h); for (let i = 0; i < 260; i++) { const x = (i * 397) % w, y = (i * 211) % h; c.fillStyle = i % 2 ? 'rgba(80,74,66,.10)' : 'rgba(255,250,238,.12)'; c.beginPath(); c.ellipse(x, y, 10 + (i % 7) * 9, 8 + (i % 5) * 8, 0, 0, 7); c.fill(); } c.fillStyle = 'rgba(250,248,240,.85)'; c.fillRect(0, h * .66, w, 13); for (let i = 0; i < 70; i++) { c.fillStyle = 'rgba(96,104,70,.30)'; c.beginPath(); c.arc(w * .5 + Math.sin(i * 12.9) * w * .3, h * .52 + Math.sin(i * 78.2) * h * .28, 11, 0, 7); c.fill(); } c.strokeStyle = 'rgba(70,62,56,.6)'; c.lineWidth = 3; c.beginPath(); c.moveTo(760, 0); c.lineTo(742, 90); c.lineTo(775, 170); c.lineTo(752, 260); c.stroke(); });
    b(7.4, 2.8, .3, cel(0xffffff, { map: face, rim: 0 }), 2.6, 1.4, ZN - .9, 1);
    fence(3, '#8d8478', 0x9a7a62, .75); tufts(230, 0x6f8f4c); bench(-7.9, -3.2, 0xa07a52); bench(7.9, 3.2, 0xa07a52); lamp(-8.9, 13, 5.6, 0xffe2a4); lamp(8.9, -13, 5.6, 0xffe2a4);
    // 近所の家。金網のすぐ外
    [[-7.4, 24.4, 6.2, 3.3, 0xf1e4cd, 0xa9574a], [.4, 25.6, 5.4, 3.1, 0xdfe3e4, 0x5c6f8a], [7.6, 24.6, 6.4, 3.9, 0xefdcc0, 0x7a6254], [-14.5, 12, 5.6, 3.4, 0xe9dcc6, 0x4d6f73], [14.6, 9, 5.4, 3.6, 0xf4ead9, 0xa9574a]].forEach(([x, z, w, h, wall, top], i) => { b(w, h, 5, wall, x, h / 2, z, 1); roof(w + .8, 5.6, 1.7, top, x, h, z); for (const s of [-1, 1]) pane(1, .9, x + s * w * .25, h * .55, z - 2.53, i % 2 ? 0xbfd6e6 : 0xffe3a0); });
    b(.9, 1.7, .7, 0xd8453a, -4.6, .85, ZN + .8, 1); pane(.7, .6, -4.6, 1.2, ZN + .44, 0xf4f8fb); // 自動販売機
  }
  if (kind === 'fixed') {
    // 直した町のコート。金網も壁も塗り直し、子どもが打っている
    const face = paint(1024, 384, (c, w, h) => { c.fillStyle = '#f3ead6'; c.fillRect(0, 0, w, h); c.fillStyle = '#fff'; c.fillRect(0, h * .66, w, 13); c.lineWidth = 16; [['#e4574a', 200, 150], ['#f0b13a', 420, 120], ['#3f8fcb', 640, 160], ['#5fae56', 850, 125]].forEach(([k, x, y], i) => { c.strokeStyle = k; c.beginPath(); c.arc(x, y, 52, 0, 7); c.stroke(); c.lineWidth = 10; c.beginPath(); c.moveTo(x - 40, y - 30); c.quadraticCurveTo(x, y + 22, x + 40, y - 30); c.stroke(); c.lineWidth = 16; }); });
    b(7.4, 2.8, .3, cel(0xffffff, { map: face, rim: 0 }), 2.6, 1.4, ZN - .9, 1); fence(3, '#dfe8ee', 0x3f8f6a, .7); bench(-7.9, -3.2, 0xf0b13a); bench(7.9, 3.2, 0x3f8fcb);
    [[-7.4, 24.4, 6.2, 3.3, 0xf1e4cd, 0xa9574a], [.4, 25.6, 5.4, 3.1, 0xdfe3e4, 0x5c6f8a], [7.6, 24.6, 6.4, 3.9, 0xefdcc0, 0x7a6254]].forEach(([x, z, w, h, wall, top]) => { b(w, h, 5, wall, x, h / 2, z, 1); roof(w + .8, 5.6, 1.7, top, x, h, z); for (const s of [-1, 1]) pane(1, .9, x + s * w * .25, h * .55, z - 2.53); });
    const kids = people([[1.3, -2.6, 2.7], [2.5, -1.8, 3.5], [.3, -1.2, 3.1], [-1.6, 3, 3.1], [2.4, 5, 3.2]].map(([x, z, turn]) => ({ p: V(x / .74, .3, z / .74), turn })), true, 'stand', 'stand'); kids.scale.setScalar(.74); put(kids);
  }
  if (kind === 'club') {
    fence(3.4, '#3d6a58', 0x2f5a4a, .55, 0x2f6f58);
    // クラブハウス。前にテラス
    b(15, 3.6, 5, 0xf6f1e6, 0, 1.8, 26.4, 1); b(16, .28, 6.4, 0x2f5a7c, 0, 3.75, 26, 1); b(7, 2.2, 4.4, 0xf6f1e6, 3.2, 4.9, 27, 1); b(7.8, .26, 5.2, 0x2f5a7c, 3.2, 6.1, 26.8, 1);
    for (let i = 0; i < 6; i++) { pane(1.7, 1.7, -6 + i * 2.4, 2.35, 23.85, i % 2 ? 0xffe9b0 : 0xcfe6f2); b(.12, 3.6, .12, 0xffffff, -7.2 + i * 2.9, 1.8, 23.1); } for (let i = 0; i < 3; i++) pane(1.3, 1.1, 1.2 + i * 2, 5, 24.75);
    for (const [x, c] of [[-5.6, 0xe4574a], [5.9, 0xf0b13a]]) { a(post(2.6, .04), 0xffffff, x, 1.3, 21.6); a(new THREE.ConeGeometry(1.35, .6, 8), c, x, 2.7, 21.6, 1); a(new THREE.CylinderGeometry(.5, .5, .06, 16), 0xffffff, x, .75, 21.6, .6); }
    for (const s of [-1, 1]) { b(1, 1.1, 36, 0x4f8f4a, s * (XS + 1.1), .55, 0); lamp(s * 8.9, 12.5, 7.5); lamp(s * 8.9, -12.5, 7.5); for (let i = 0; i < 2; i++) bench(s * 8.2, -4 + i * 8, 0xffffff); }
  }
  if (kind === 'own') {
    // 低い石垣のむこうに、町と海
    const stone = paint(512, 128, (c, w, h) => { c.fillStyle = '#8f877c'; c.fillRect(0, 0, w, h); for (let y = 0; y < 4; y++) for (let x = 0; x < 9; x++) { c.fillStyle = ['#c9c0b2', '#bdb4a7', '#d5cdbf', '#b2aa9e'][(x * 5 + y * 3) % 4]; c.fillRect(x * 60 - (y % 2) * 30 + 2, y * 32 + 2, 56, 28); } }); stone.wrapS = THREE.RepeatWrapping; stone.repeat.x = 6; const sm = cel(0xffffff, { map: stone, rim: 0 });
    for (const [w, d, x, z] of [[XS * 2, .5, 0, ZN], [XS * 2, .5, 0, ZS], [.5, ZN - ZS, -XS, 0], [.5, ZN - ZS, XS, 0]]) { b(w, .85, d, sm, x, .42, z); b(w + .1, .1, d + .12, 0xe6dfd2, x, .9, z); }
    // 道具小屋と、大きな木
    b(3.4, 2.4, 2.6, 0xc98d55, -6.6, 1.2, 22.4, 1); roof(4, 3.2, 1.2, 0x2f5a7c, -6.6, 2.4, 22.4); pane(.9, .8, -7.3, 1.5, 21.08); b(.9, 1.8, .06, 0x8a5f3a, -5.8, .9, 21.08, .6);
    a(new THREE.CylinderGeometry(.28, .42, 3.6, 8), 0x7d5b45, 6.7, 1.8, 22.6); for (const [x, y, z, r] of [[6.7, 4.9, 22.8, 1.9], [8.5, 4.3, 22.6, 1.25], [4.9, 4.2, 22.6, 1.3], [6.9, 6.6, 22.8, 1.35], [5.5, 5.9, 22.7, 1.25], [8.2, 5.8, 22.7, 1.3], [6.2, 3.9, 21.9, 1.2], [7.6, 4.0, 21.8, 1.1]]) set.leaves.push(a(new THREE.SphereGeometry(r, 24, 16), 0x5f9a4a, x, y, z, 1.2));
    bench(-8.2, 0, 0xffffff); bench(8.2, 0, 0xffffff); lamp(-8.9, 15, 6); lamp(8.9, 15, 6);
    // 自分の旗
    a(post(6.4, .05), 0xffffff, 1.4, 3.2, 21.4); const f = a(new THREE.PlaneGeometry(2.1, 1.25, 8, 1).translate(1.05, 0, 0), cel(0xf0b13a, { rim: 0, side: THREE.DoubleSide }), 1.4, 5.7, 21.4); f.castShadow = false; f.userData.p0 = f.geometry.attributes.position.array.slice(); set.flags.push(f);
  }
  if (kind === 'school') {
    fence(3.2, '#7fa58c', 0x3f7a5a, .7); tufts(120, 0x6f9a4c); bench(-7.9, -3.2, 0x3f8f6a); bench(7.9, 3.2, 0x3f8f6a); lamp(-8.9, 13, 6); lamp(8.9, -13, 6);
    // 校舎。窓が並び、まん中に時計
    b(30, 9.6, 6, 0xf1ead8, 0, 4.8, 34, 1); b(30.8, .4, 6.8, 0x8b98a6, 0, 9.8, 34, .8); b(5.4, 12, 6.6, 0xe7dcc4, 0, 6, 33.6, 1); b(6, .4, 7.2, 0x8b98a6, 0, 12.2, 33.6, .8);
    for (let y = 0; y < 3; y++) for (let i = 0; i < 10; i++) { const x = (i < 5 ? -13.6 : 4.2) + (i % 5) * 2.35; pane(1.7, 1.5, x, 1.9 + y * 3, 30.95, (i * 3 + y * 5) % 7 ? 0xbfd9ea : 0xffe9b0); }
    const clock = paint(256, 256, c => { c.fillStyle = '#fff'; c.beginPath(); c.arc(128, 128, 120, 0, 7); c.fill(); c.strokeStyle = '#2b3a4a'; c.lineWidth = 14; c.stroke(); c.lineCap = 'round'; for (const [q, r, w] of [[-2.2, 62, 16], [-.5, 92, 11]]) { c.lineWidth = w; c.beginPath(); c.moveTo(128, 128); c.lineTo(128 + Math.cos(q) * r, 128 + Math.sin(q) * r); c.stroke(); } });
    const dial = new THREE.Mesh(new THREE.CircleGeometry(1.25, 32).rotateY(Math.PI), new THREE.MeshBasicMaterial({ map: clock })); dial.position.set(0, 10, 30.25); put(dial); pane(2.6, 2.4, 0, 1.3, 30.25, 0x5b6f80);
    // 部室と、立てかけた得点板
    b(5.6, 2.6, 3.2, 0xd8c7a4, 6.2, 1.3, 22.6, 1); b(6.2, .2, 3.9, 0x3f7a5a, 6.2, 2.7, 22.5, 1); b(1, 2, .08, 0x3f6f8a, 4.7, 1, 20.96, .6); pane(1.7, .9, 7.2, 1.6, 20.96, 0xffe9b0); b(1.7, 1.1, .1, 0x24504a, -5.6, .95, 20.4, .8);
    // 校庭の木。季節で色が変わる
    for (const [x, z] of [[-8.6, 23.6], [-13.4, 21], [13.6, 22]]) { a(new THREE.CylinderGeometry(.2, .32, 3, 8), 0x7d5b45, x, 1.5, z); for (const [dx, y, dz, r] of [[0, 4.2, 0, 1.6], [1.2, 3.7, .2, 1.1], [-1.2, 3.6, -.2, 1.1], [.2, 5.3, .1, 1.1]]) set.leaves.push(a(new THREE.SphereGeometry(r, 20, 14), 0x5f9a4a, x + dx, y, z + dz, 1.2)); }
  }
  if (kind === 'academy') {
    fence(3.6, '#44607c', 0x24406e, .5, 0x24406e);
    for (const s of [-1, 1]) { lamp(s * 8.9, 13, 9.5); lamp(s * 8.9, -13, 9.5); lamp(s * 8.9, 0, 9.5); bench(s * 8.2, -4, 0xffffff); }
    // 奥の寮。横に長く、明かりがともる
    b(34, 8, 6, 0xe9eef2, 0, 4, 42, 1); b(35, .4, 7, 0x24406e, 0, 8.2, 42, 1); for (let y = 0; y < 2; y++) for (let i = 0; i < 14; i++) { pane(1.5, 1.7, -15.6 + i * 2.4, 2.4 + y * 3.4, 38.95, (i * 5 + y * 3) % 4 ? 0xcfe3f0 : 0xffe3a0); b(1.8, .12, .5, 0x24406e, -15.6 + i * 2.4, 1.4 + y * 3.4, 38.8); }
    // となりのコート。だれかがいつも打っている
    for (const s of [-1, 1]) { const g = new THREE.Mesh(new THREE.PlaneGeometry(13, 30).rotateX(-Math.PI / 2), cel(0x2f6f9f, { rim: 0 })); g.position.set(s * 17, .01, 4); put(g); b(11, .95, .04, 0xf4f7fb, s * 17, .48, 4); for (const q of [-5.4, 5.4]) b(.08, .02, 24, 0xffffff, s * 17 + q, .03, 4); for (const q of [-12, 12]) b(10.8, .02, .08, 0xffffff, s * 17, .03, 4 + q); }
    put(people([[-17, 13, Math.PI], [-15, -7, 0], [17, 12, Math.PI], [15.4, -6, 0], [18.6, 13, Math.PI]].map(([x, z, turn]) => ({ p: V(x, 0, z), turn })), true, 'stand', 'stand'));
    // コートの番号と、名札の板。いちばん上の列だけ金色
    for (const [i, x] of [7.2, 5.8, 4.4, 3].entries()) { const n = paint(128, 128, c => { c.fillStyle = i ? '#24406e' : '#f0b13a'; c.fillRect(0, 0, 128, 128); c.fillStyle = i ? '#fff' : '#24303f'; c.font = '900 100px sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(`${i + 1}`, 64, 70); }), m = new THREE.Mesh(new THREE.PlaneGeometry(1.1, 1.1).rotateY(Math.PI), new THREE.MeshBasicMaterial({ map: n })); m.position.set(x, 4.5, ZN - .06); put(m); }
    const tags = paint(512, 256, c => { c.fillStyle = '#8a6a48'; c.fillRect(0, 0, 512, 256); for (let y = 0; y < 4; y++) for (let x = 0; x < 9; x++) { if ((x * 7 + y * 5) % 11 === 0) continue; c.fillStyle = y ? '#f6f1e2' : '#ffd76a'; c.fillRect(16 + x * 55, 14 + y * 60, 42, 46); c.fillStyle = '#5a4a3a'; c.fillRect(24 + x * 55, 32 + y * 60, 26, 5); c.fillRect(24 + x * 55, 43 + y * 60, 18, 5); } });
    const board = new THREE.Mesh(new THREE.PlaneGeometry(3.6, 1.8).rotateY(Math.PI), new THREE.MeshBasicMaterial({ map: tags })); board.position.set(5.1, 2.6, ZN - .3); put(board); b(3.8, .14, .3, 0x5f4630, 5.1, 3.56, ZN - .25, .8);
  }
}
