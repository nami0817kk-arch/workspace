// 人と話す部屋。コートの手前に箱を1つ置き、中の物だけ替える。壁は影を落とさない。
import * as THREE from 'three';
import { cel, ink, LIGHT } from './look.js';

const Z = -4.7, X = 3.3, H = 2.75;   // 奥の壁・横の壁・天井
const LIT = { locker: [[1.0, .99, .96], [.66, .66, .82]], clinic: [[1.05, 1.03, .98], [.76, .77, .88]], home: [[1.08, 1.0, .90], [.80, .72, .78]], living: [[.92, .86, .98], [.52, .50, .74]], bakery: [[1.14, 1.0, .82], [.84, .68, .68]], airport: [[.98, 1.0, 1.08], [.60, .64, .88]], atelier: [[1.10, .98, .86], [.74, .64, .76]] };

export function buildRooms(scene) {
  const rooms = {};
  const paint = (w, h, f) => { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; };
  function room(name, wall, dado, floor, tile, fill) {
    const g = rooms[name] = new THREE.Group(); g.visible = false; scene.add(g);
    const put = (geo, mat, x, y, z, line = 0) => { const m = new THREE.Mesh(geo, typeof mat === 'number' ? cel(mat, { rim: .15 }) : mat); m.position.set(x, y, z); m.receiveShadow = true; g.add(m); if (line) m.add(new THREE.Mesh(geo, ink(line))); return m; };
    const box = (w, h, d, mat, x, y, z, line = .8) => put(new THREE.BoxGeometry(w, h, d), mat, x, y, z, line);
    const flat = (w, h, map, x, y, z) => put(new THREE.PlaneGeometry(w, h).rotateY(Math.PI), new THREE.MeshBasicMaterial({ map }), x, y, z);
    // 床と壁。壁は光の向きに左右されないよう、塗りつぶす
    const ft = paint(512, 512, (c, w) => { c.fillStyle = floor; c.fillRect(0, 0, w, w); c.strokeStyle = tile; c.lineWidth = 3; for (let i = 0; i <= 4; i++) { c.beginPath(); c.moveTo(i * 128, 0); c.lineTo(i * 128, w); c.moveTo(0, i * 128); c.lineTo(w, i * 128); c.stroke(); } }); ft.wrapS = ft.wrapT = THREE.RepeatWrapping; ft.repeat.set(3, 4);
    put(new THREE.PlaneGeometry(X * 2, 9).rotateX(-Math.PI / 2), cel(0xffffff, { map: ft, rim: 0 }), 0, .014, Z - 4.5);
    const wt = paint(16, 512, (c, w, h) => { const s = c.createLinearGradient(0, 0, 0, h); s.addColorStop(0, wall[0]); s.addColorStop(1, wall[1]); c.fillStyle = s; c.fillRect(0, 0, w, h); c.fillStyle = dado; c.fillRect(0, h * .62, w, h * .015); c.fillRect(0, h * .965, w, h); }), wm = new THREE.MeshBasicMaterial({ map: wt }), side = new THREE.MeshBasicMaterial({ map: wt, color: 0xd9dbe6 });
    put(new THREE.PlaneGeometry(X * 2, H).rotateY(Math.PI), wm, 0, H / 2, Z); put(new THREE.PlaneGeometry(X * 2, H), side, 0, H / 2, Z - 9);
    for (const s of [-1, 1]) put(new THREE.PlaneGeometry(9, H).rotateY(-s * Math.PI / 2), side, s * X, H / 2, Z - 4.5);
    put(new THREE.PlaneGeometry(X * 2, 9).rotateX(Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xe9ecf2 }), 0, H, Z - 4.5);
    for (const x of [-1.5, 1.5]) put(new THREE.PlaneGeometry(.3, 1.6).rotateX(Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xffffff }), x, H - .01, Z - 1.6);
    fill({ put, box, flat }); return g;
  }
  const pipe = (r, h) => new THREE.CylinderGeometry(r, r, h, 14);

  room('locker', ['#d5dde8', '#aebccd'], '#6d7f95', '#8793a3', '#77838f', ({ put, box }) => {
    for (let i = 0; i < 11; i++) {
      const x = (i - 5) * .58, open = i === 7; box(.56, 1.95, .44, open ? 0x18304c : [0x2f6fa8, 0x2a659b][i % 2], x, 1.03, Z + .02 - .24);
      if (open) { const d = box(.03, 1.88, .5, 0x3a7ab4, x + .28, 1.03, Z - .7); d.rotation.y = .3; box(.24, .4, .06, 0xf0b13a, x - .02, 1.3, Z - .47, .6); for (const s of [-1, 1]) box(.1, .2, .06, 0xf0b13a, x - .02 + s * .15, 1.41, Z - .47, .6).rotation.z = s * .5; box(.4, .02, .02, 0xb9c3cf, x, 1.56, Z - .47, 0); continue; }
      for (let k = 0; k < 4; k++) box(.26, .016, .01, 0x173a5c, x, 1.74 - k * .055, Z - .443, 0);
      box(.03, .12, .03, 0xe8edf2, x - .2, 1.05, Z - .46, .5); box(.2, .07, .008, 0xf4f1e4, x, 1.42, Z - .444, 0);
    }
    box(2.7, .07, .42, 0xc98d55, 1.3, .46, Z - 1.25, 1); for (const x of [.25, 2.35]) box(.07, .42, .34, 0x4b5663, x, .22, Z - 1.25);
    // タオルと靴とかばん
    box(.42, .1, .3, 0xffffff, 1.95, .545, Z - 1.25); box(.42, .05, .3, 0xf0b13a, 1.95, .62, Z - 1.25, 0);
    const bag = put(new THREE.CapsuleGeometry(.17, .62, 6, 14).rotateZ(Math.PI / 2), 0xc8463a, -1.65, .19, Z - .95, 1); bag.rotation.y = .25; for (const x of [.62, .86]) box(.1, .09, .27, 0xf4f6f8, x, .075, Z - 1.25);
  });

  room('clinic', ['#eef3ee', '#cfe0d8'], '#7fae9c', '#d9d2c2', '#c6bda9', ({ put, box, flat }) => {
    // 窓の外は夕方の木
    const view = paint(512, 360, (c, w, h) => { const s = c.createLinearGradient(0, 0, 0, h); s.addColorStop(0, '#8fc0ea'); s.addColorStop(1, '#ffe6bd'); c.fillStyle = s; c.fillRect(0, 0, w, h); for (let i = 0; i < 46; i++) { const x = (i * 97) % w, y = h - 20 - (i * 53) % 90, r = 34 + (i * 29) % 34; c.fillStyle = ['#5f9a57', '#76ad5f', '#4d8751'][i % 3]; c.beginPath(); c.arc(x, y + 30, r, 0, 7); c.fill(); } });
    flat(1.7, 1.15, view, -1.45, 1.62, Z - .02); for (const [w, h, x, y] of [[1.86, .08, 0, .6], [1.86, .08, 0, -.6], [.08, 1.28, .89, 0], [.08, 1.28, -.89, 0], [.05, 1.2, 0, 0]]) box(w, h, .07, 0xffffff, -1.45 + x, 1.62 + y, Z - .05, .5);
    // 施術台
    box(1.95, .16, .72, 0x3f9d86, 1.75, .78, Z - 1.1, 1); box(.4, .1, .4, 0xffffff, 2.4, .9, Z - 1.1); for (const x of [.95, 2.5]) for (const z of [-.26, .26]) put(pipe(.028, .72), 0xb9c3cf, x, .36, Z - 1.1 + z, .6);
    // 体の図。筋肉の向きだけを線で描く
    const chart = paint(300, 420, (c, w, h) => { c.fillStyle = '#fbfaf4'; c.fillRect(0, 0, w, h); c.strokeStyle = '#c9654f'; c.fillStyle = '#eeb09a'; c.lineWidth = 6; const l = (...p) => { c.beginPath(); p.forEach(([x, y], i) => i ? c.lineTo(x, y) : c.moveTo(x, y)); c.lineCap = c.lineJoin = 'round'; c.lineWidth = 34; c.strokeStyle = '#c9654f'; c.stroke(); c.lineWidth = 25; c.strokeStyle = '#eeb09a'; c.stroke(); }; c.beginPath(); c.arc(150, 62, 26, 0, 7); c.fill(); c.stroke(); l([150, 118], [150, 210]); l([112, 122], [188, 122]); l([112, 122], [84, 190], [74, 246]); l([188, 122], [216, 190], [226, 246]); l([136, 214], [126, 296], [122, 372]); l([164, 214], [174, 296], [178, 372]); c.strokeStyle = '#a9b6bd'; c.lineWidth = 3; for (let i = 0; i < 5; i++) { c.beginPath(); c.moveTo(236, 90 + i * 26); c.lineTo(282, 90 + i * 26); c.stroke(); } });
    flat(.62, .87, chart, .62, 1.75, Z - .02); box(.66, .91, .02, 0x8a6a48, .62, 1.75, Z - .005, .6);
    // 棚。巻いた布とびん
    box(1.15, .04, .3, 0xb98a5a, 2.1, 1.5, Z - .16); box(1.15, .04, .3, 0xb98a5a, 2.1, 1.95, Z - .16);
    for (let i = 0; i < 5; i++) put(new THREE.CylinderGeometry(.075, .075, .24, 16).rotateX(Math.PI / 2), [0xffffff, 0x9fd0c0, 0xffffff, 0xf4d7a0, 0xffffff][i], 1.68 + i * .19, 1.6, Z - .16, .6); for (let i = 0; i < 5; i++) put(pipe(.045, .2), [0x4f8fc0, 0xe8a24a, 0xf4f6f8, 0x5fae86, 0xc8584a][i], 1.7 + i * .17, 2.07, Z - .16, .6);
    // 丸いす
    put(pipe(.2, .07), 0x2f6fa8, -1.0, .52, Z - 1.2, 1); put(pipe(.03, .5), 0xb9c3cf, -1.0, .26, Z - 1.2, .6);
  });
  room('home', ['#f6ead6', '#ecd6b8'], '#b98a5a', '#c99a68', '#b0804f', ({ put, box, flat }) => {
    // 夕方の台所。流しの上の窓、棚、冷蔵庫には写真が何枚も貼ってある
    const view = paint(512, 300, (c, w, h) => { const s = c.createLinearGradient(0, 0, 0, h); s.addColorStop(0, '#7f9fd0'); s.addColorStop(.6, '#ffc48a'); s.addColorStop(1, '#ffe2b0'); c.fillStyle = s; c.fillRect(0, 0, w, h); for (let i = 0; i < 7; i++) { const x = i * 80 - 20, y = 190 + (i * 37) % 40; c.fillStyle = ['#8a6a78', '#7a5f74'][i % 2]; c.fillRect(x, y, 78, h); c.beginPath(); c.moveTo(x - 6, y); c.lineTo(x + 39, y - 34); c.lineTo(x + 84, y); c.fill(); c.fillStyle = '#ffe9a8'; c.fillRect(x + 22, y + 26, 18, 18); } });
    flat(1.5, .85, view, -.55, 1.72, Z - .02); for (const [w, h, x, y] of [[1.64, .07, 0, .45], [1.64, .07, 0, -.45], [.07, .96, .79, 0], [.07, .96, -.79, 0], [.045, .9, 0, 0]]) box(w, h, .07, 0xfffaf0, -.55 + x, 1.72 + y, Z - .05, .5);
    for (const s of [-1, 1]) for (let i = 0; i < 3; i++) box(.13, .98, .05, i % 2 ? 0xf0c98a : 0xf6d79c, -.55 + s * (.86 + i * .1), 1.74, Z - .11 - (i % 2) * .02, .5);
    // 流し台と食器
    box(3.0, .06, .62, 0xf4efe6, -.6, .9, Z - .33, 1); for (let i = 0; i < 5; i++) { box(.57, .82, .56, [0xd9a86c, 0xd2a066][i % 2], -1.8 + i * .6, .45, Z - .31); box(.16, .022, .02, 0x8a5f3a, -1.8 + i * .6, .76, Z - .6, 0); }
    put(new THREE.CylinderGeometry(.13, .115, .15, 20), 0xc8463a, .32, 1.01, Z - .34, 1); put(new THREE.CylinderGeometry(.137, .137, .02, 20), 0xe07a6a, .32, 1.095, Z - .34, .8); put(new THREE.SphereGeometry(.022, 10, 8), 0x3a2f34, .32, 1.12, Z - .34, .5); for (const s of [-1, 1]) box(.05, .02, .04, 0x3a2f34, .32 + s * .15, 1.05, Z - .34, .4);
    for (let i = 0; i < 3; i++) put(new THREE.CylinderGeometry(.045, .04, .09, 14), [0xffffff, 0x9fc0d8, 0xf0b13a][i], -1.35 + i * .13, .975, Z - .36, .6);
    put(new THREE.CylinderGeometry(.06, .05, .12, 14), 0xc97a4a, -.02, .99, Z - .22, .6); for (let i = 0; i < 7; i++) { const a = i * .9, l = put(new THREE.SphereGeometry(.05, 8, 6).scale(1, .5, .6), [0x6ea95a, 0x5c9650][i % 2], -.02 + Math.cos(a) * .06, 1.1 + (i % 3) * .035, Z - .22 - Math.sin(a) * .05, .5); l.rotation.z = Math.cos(a) * .7; }
    // 冷蔵庫と写真
    box(.82, 1.84, .66, 0xeef2f0, 1.55, .92, Z - .35, 1); box(.82, .014, .012, 0x9aa8a8, 1.55, 1.18, Z - .684, 0); for (const [y, h] of [[1.36, .26], [.95, .32]]) box(.028, h, .03, 0xb4c0c0, 1.22, y, Z - .7, .5);
    const shot = (bg, f) => paint(128, 96, (c, w, h) => { c.fillStyle = '#fff'; c.fillRect(0, 0, w, h); c.fillStyle = bg; c.fillRect(7, 7, w - 14, h - 14); f(c); }), kid = (c, x, k, col) => { c.fillStyle = '#ffdcc0'; c.beginPath(); c.arc(x, 44 - 8 * k, 9 * k, 0, 7); c.fill(); c.fillStyle = '#23262e'; c.beginPath(); c.arc(x, 41 - 8 * k, 9 * k, Math.PI, 0); c.fill(); c.fillStyle = col; c.fillRect(x - 9 * k, 44 + k, 18 * k, 89 - 44 - k); };
    [['#3f8fcb', c => { kid(c, 64, 1, '#ffffff'); c.strokeStyle = '#d8372f'; c.lineWidth = 4; c.beginPath(); c.ellipse(92, 36, 9, 13, .4, 0, 7); c.stroke(); }, 1.42, 1.62, .06], ['#74ad4e', c => { kid(c, 44, .8, '#f0b13a'); kid(c, 80, 1.25, '#d98a86'); }, 1.66, 1.55, -.05], ['#cc6a3f', c => { kid(c, 56, 1, '#2f6fd6'); c.fillStyle = '#f6d24a'; c.fillRect(80, 30, 18, 20); c.fillRect(87, 50, 4, 14); }, 1.5, 1.4, -.04], ['#f3d9a0', c => { c.strokeStyle = '#c8463a'; c.lineWidth = 5; c.beginPath(); c.arc(64, 48, 20, 0, 7); c.stroke(); c.beginPath(); c.moveTo(46, 40); c.quadraticCurveTo(64, 56, 82, 40); c.stroke(); }, 1.76, 1.36, .07]].forEach(([bg, f, x, y, a]) => { flat(.21, .157, shot(bg, f), x, y, Z - .688).rotation.z = a; put(new THREE.SphereGeometry(.013, 8, 6), 0xd8372f, x, y + .068, Z - .692, .4); });
    // 子どものころのトロフィーを並べた棚
    box(.95, .035, .24, 0xa8754a, -2.35, 1.62, Z - .13); [[.2, 0xf0b13a], [.15, 0xc9d2da], [.24, 0xf0b13a]].forEach(([h, c], i) => { const x = -2.62 + i * .27; put(new THREE.CylinderGeometry(.045, .055, .04, 14), 0x4a3a34, x, 1.66, Z - .13, .5); put(new THREE.CylinderGeometry(.012, .016, h * .4, 8), c, x, 1.68 + h * .2, Z - .13, .4); put(new THREE.CylinderGeometry(h * .32, h * .12, h * .6, 16), c, x, 1.68 + h * .7, Z - .13, .6); });
    // つり下げた明かり
    put(new THREE.CylinderGeometry(.006, .006, .5, 6), 0x3a2f34, .75, H - .25, Z - 1.0); put(new THREE.CylinderGeometry(.05, .2, .17, 20, 1, true), cel(0xe8742c, { side: THREE.DoubleSide, rim: .2 }), .75, H - .55, Z - 1.0, .6); put(new THREE.SphereGeometry(.07, 14, 10), new THREE.MeshBasicMaterial({ color: 0xfff6d8 }), .75, H - .6, Z - 1.0);
  });
  // ── 大切な人に会う所。町のパン屋・夜の空港・絵描きの部屋 ──
  room('bakery', ['#f7e3c4', '#c98f5c'], '#8a5a3a', '#d8b48a', '#c39a70', ({ put, box, flat }) => {
    // パンの棚3段。色と形を替えて並べる
    const loaf = [() => new THREE.SphereGeometry(.1, 14, 10).scale(1, .72, .9), () => new THREE.CapsuleGeometry(.055, .24, 5, 12).rotateZ(Math.PI / 2), () => new THREE.BoxGeometry(.24, .17, .16), () => new THREE.TorusGeometry(.075, .04, 8, 18).rotateX(Math.PI / 2)];
    for (let r = 0; r < 3; r++) { const y = 1.02 + r * .44; box(2.7, .045, .42, 0xa8703f, .95, y, Z - .23, 1); for (let i = 0; i < 9; i++) if ((i * 7 + r * 5) % 9 > 1) { const k = (i + r) % 4, m = put(loaf[r === 2 ? 1 : k](), [0xd99a4e, 0xe8b468, 0xc47f3c, 0xf0c582][(i + r * 2) % 4], -.27 + i * .305, y + [.09, .08, .11, .06][r === 2 ? 1 : k], Z - .26, .8); m.rotation.y = (i % 3 - 1) * .3; } }
    for (const x of [-.38, 2.28]) box(.06, 2.0, .42, 0x8a5a34, x, 1.0, Z - .23, 1);
    // 窓の外は夕方の町
    const view = paint(420, 420, (c, w, h) => { const s = c.createLinearGradient(0, 0, 0, h); s.addColorStop(0, '#6f7fc0'); s.addColorStop(.55, '#ff9f76'); s.addColorStop(1, '#ffd59a'); c.fillStyle = s; c.fillRect(0, 0, w, h); for (let i = 0; i < 6; i++) { const x = i * 78 - 20, y = 220 + (i * 41) % 70; c.fillStyle = ['#6a5078', '#584468'][i % 2]; c.fillRect(x, y, 76, h); c.beginPath(); c.moveTo(x - 6, y); c.lineTo(x + 38, y - 36); c.lineTo(x + 82, y); c.fill(); c.fillStyle = '#ffe19a'; c.fillRect(x + 16, y + 34, 16, 20); c.fillRect(x + 44, y + 34, 16, 20); } });
    flat(1.5, 1.4, view, -1.75, 1.6, Z - .02); for (const [w, h, x, y] of [[1.66, .09, 0, .74], [1.66, .09, 0, -.74], [.09, 1.56, .79, 0], [.09, 1.56, -.79, 0], [.05, 1.4, 0, 0]]) box(w, h, .08, 0x7a4a2c, -1.75 + x, 1.6 + y, Z - .05, .6);
    // しま模様の日よけ
    for (let i = 0; i < 9; i++) box(.2, .26, .3, i % 2 ? 0xfff6e6 : 0xd9583f, -2.55 + i * .2, 2.42, Z - .2, .5).rotation.x = .5;
    // 売り台、はかり、紙袋、かご
    box(1.5, .06, .6, 0xf4e6cc, -2.1, .94, Z - 1.0, 1); box(1.44, .9, .54, 0xb5763f, -2.1, .46, Z - 1.0, .8); for (let i = 0; i < 4; i++) box(.3, .66, .02, 0xc98f5c, -2.63 + i * .35, .47, Z - 1.28, .5);
    box(.2, .3, .13, 0xd9b98c, -1.62, 1.12, Z - 1.0, .8); box(.17, .24, .12, 0xe6caa0, -1.86, 1.09, Z - .92, .8); put(new THREE.CylinderGeometry(.2, .16, .13, 18), 0xb07f45, -2.4, 1.04, Z - 1.02, .8); for (let i = 0; i < 4; i++) put(loaf[0](), [0xe8b468, 0xd99a4e][i % 2], -2.4 + Math.cos(i * 1.7) * .09, 1.14, Z - 1.02 + Math.sin(i * 1.7) * .08, .6);
    for (const x of [-.95, 1.2]) { put(new THREE.CylinderGeometry(.006, .006, .5, 6), 0x3a2f34, x, H - .25, Z - 1.1); put(new THREE.CylinderGeometry(.05, .19, .16, 20, 1, true), cel(0x3f6f62, { side: THREE.DoubleSide, rim: .2 }), x, H - .55, Z - 1.1, .6); put(new THREE.SphereGeometry(.07, 14, 10), new THREE.MeshBasicMaterial({ color: 0xfff0c0 }), x, H - .6, Z - 1.1); }
  });
  room('airport', ['#c9d3e4', '#8fa0bd'], '#5f6f8f', '#a9b4c6', '#97a4b8', ({ put, box, flat }) => {
    // 大きな窓の外に、夜の滑走路と飛行機
    const view = paint(1100, 420, (c, w, h) => {
      const s = c.createLinearGradient(0, 0, 0, h); s.addColorStop(0, '#0f1a44'); s.addColorStop(.6, '#3a3f80'); s.addColorStop(.72, '#8a6a94'); s.addColorStop(.73, '#232a48'); s.addColorStop(1, '#2f3858'); c.fillStyle = s; c.fillRect(0, 0, w, h); c.fillStyle = '#fff'; for (let i = 0; i < 40; i++) c.fillRect((i * 131) % w, (i * 53) % 190, 2, 2);
      for (let i = 0; i < 26; i++) { c.fillStyle = ['#ffd27a', '#7ad0ff'][i % 2]; c.fillRect(i * 44, 318 + (i % 2) * 34, 7, 4); }
      const o = 330; c.fillStyle = '#eef2fa'; c.beginPath(); c.moveTo(o, 292); c.quadraticCurveTo(o + 10, 252, o + 70, 250); c.lineTo(o + 380, 250); c.lineTo(o + 440, 170); c.lineTo(o + 480, 170); c.lineTo(o + 455, 262); c.quadraticCurveTo(o + 440, 296, o + 370, 300); c.lineTo(o + 40, 302); c.fill(); c.fillStyle = '#e0a03a'; c.beginPath(); c.moveTo(o + 402, 222); c.lineTo(o + 440, 170); c.lineTo(o + 480, 170); c.lineTo(o + 466, 222); c.fill(); c.fillRect(o + 60, 276, 370, 5); c.fillStyle = '#ffe9b0'; for (let i = 0; i < 15; i++) c.fillRect(o + 90 + i * 19, 260, 9, 9); c.fillStyle = '#c3cde0'; c.beginPath(); c.moveTo(o + 170, 284); c.lineTo(o + 270, 284); c.lineTo(o + 350, 344); c.lineTo(o + 312, 344); c.fill(); });
    flat(6.2, 1.95, view, 0, 1.5, Z - .02); for (let i = 0; i < 6; i++) box(.07, 2.0, .1, 0xe6ebf4, -2.6 + i * 1.04, 1.5, Z - .06, .6); for (const y of [.5, 2.5]) box(6.4, .1, .12, 0xe6ebf4, 0, y, Z - .06, .6);
    // 案内の板。字は書かず、色の札だけ
    box(1.7, .52, .1, 0x18213c, 1.55, 2.38, Z - 1.0, 1); for (let r = 0; r < 3; r++) for (let i = 0; i < 4; i++) box([.16, .46, .26, .2][i], .065, .01, r === 1 && i === 3 ? 0xf0b13a : 0xdfe8fa, .95 + [0, .36, .78, 1.08][i], 2.53 - r * .145, Z - 1.06, 0);
    // 待つ人のいす
    for (let i = 0; i < 4; i++) { const x = -2.6 + i * .56; box(.5, .07, .46, 0x2f5fae, x, .45, Z - 1.0, .9); const b = box(.5, .5, .06, 0x3a70c4, x, .76, Z - .78, .9); b.rotation.x = -.14; } box(2.3, .06, .08, 0x9aa8bc, -1.76, .38, Z - 1.0, .7); for (const x of [-2.7, -.85]) box(.06, .38, .4, 0x9aa8bc, x, .19, Z - 1.0, .7);
    // 旅のかばん
    box(.42, .6, .26, 0x9c3f4a, 1.15, .4, Z - 1.35, 1); for (const x of [-.12, .12]) { box(.03, .56, .01, 0x7e303a, 1.15 + x, .4, Z - 1.49, 0); put(new THREE.CylinderGeometry(.045, .045, .04, 12).rotateZ(Math.PI / 2), 0x2a2f3a, 1.15 + x * 1.3, .05, Z - 1.35, .5); } for (const x of [-.1, .1]) box(.02, .34, .02, 0xb9c3cf, 1.15 + x, .85, Z - 1.35, .5); box(.24, .035, .035, 0x2a2f3a, 1.15, 1.02, Z - 1.35, .5);
  });
  room('atelier', ['#efe6da', '#cdbfb0'], '#8a7060', '#b8946c', '#a37f58', ({ put, box, flat }) => {
    // 斜めの窓と、夕暮れの屋根
    const view = paint(420, 420, (c, w, h) => { const s = c.createLinearGradient(0, 0, 0, h); s.addColorStop(0, '#5a78c4'); s.addColorStop(.6, '#f7a58c'); s.addColorStop(1, '#ffe0a8'); c.fillStyle = s; c.fillRect(0, 0, w, h); for (let i = 0; i < 5; i++) { const x = i * 100 - 40, y = 300 + (i * 37) % 60; c.fillStyle = ['#9a5a58', '#84505c'][i % 2]; c.beginPath(); c.moveTo(x - 10, y + 40); c.lineTo(x + 50, y - 14); c.lineTo(x + 112, y + 40); c.lineTo(x + 112, h); c.lineTo(x - 10, h); c.fill(); } });
    flat(1.7, 1.7, view, 1.75, 1.7, Z - .02); for (const [w, h, x, y] of [[1.84, .07, 0, .88], [1.84, .07, 0, -.88], [.07, 1.8, .88, 0], [.07, 1.8, -.88, 0], [.045, 1.7, .29, 0], [.045, 1.7, -.29, 0], [1.7, .045, 0, 0]]) box(w, h, .06, 0x4a4048, 1.75 + x, 1.7 + y, Z - .05, .5);
    // 絵。負けた日のコートと、うつむいた背中
    const pic = (sky, floor, man, f = () => {}) => paint(200, 240, (c, w, h) => { c.fillStyle = sky; c.fillRect(0, 0, w, h); c.fillStyle = floor; c.fillRect(0, 140, w, h); c.strokeStyle = 'rgba(255,255,255,.8)'; c.lineWidth = 4; c.beginPath(); c.moveTo(0, 200); c.lineTo(w, 176); c.stroke(); c.globalAlpha = .35; for (let i = 0; i < 26; i++) { c.fillStyle = i % 2 ? '#fff' : '#000'; c.fillRect((i * 61) % w, (i * 43) % h, 30, 3); } c.globalAlpha = 1; if (man) { c.fillStyle = man; c.beginPath(); c.ellipse(100, 150, 24, 42, .12, 0, 7); c.fill(); c.fillStyle = '#23262e'; c.beginPath(); c.arc(108, 104, 15, 0, 7); c.fill(); } f(c); });
    [['#8fa8d8', '#3f7fb8', '#f4f6fa', -2.45, 1.95, .52, .62], ['#e8a07a', '#c4603c', '#f4f6fa', -1.8, 2.02, .44, .53], ['#5a5f92', '#3a6a58', '#dfe4ee', -1.22, 1.9, .5, .6], ['#f0cf94', '#6f9f54', '#f4f6fa', -2.4, 1.2, .46, .55], ['#9aa4b4', '#6a7488', '#cfd6e4', .3, 1.98, .48, .58]].forEach(([a, b, m, x, y, w, h], i) => { box(w + .05, h + .05, .04, 0xd9c3a0, x, y, Z - .03, .7).rotation.z = 0; flat(w, h, pic(a, b, m), x, y, Z - .06); });
    // 立てかけた絵と画架
    for (const s of [-1, 1]) box(.05, 1.7, .05, 0xa8754a, -1.5 + s * .3, .85, Z - 1.05, .8).rotation.z = s * .1; box(.8, .05, .12, 0xa8754a, -1.5, .74, Z - 1.1, .8); box(.8, .96, .04, 0xf6f0e4, -1.5, 1.26, Z - 1.1, .9); flat(.76, .92, pic('#ffe3b8', '#4a94d0', null, c => { c.strokeStyle = '#8a7a74'; c.lineWidth = 3; c.beginPath(); c.arc(100, 96, 30, 0, 7); c.moveTo(66, 200); c.quadraticCurveTo(100, 110, 134, 200); c.stroke(); }), -1.5, 1.26, Z - 1.13);
    // 絵の具の台
    box(.9, .05, .5, 0xb98a5a, .62, .74, Z - .7, 1); for (const x of [.24, 1.0]) for (const z of [-.18, .18]) box(.05, .72, .05, 0x8a5f3a, x, .37, Z - .7 + z, .6); for (let i = 0; i < 6; i++) put(new THREE.CylinderGeometry(.036, .036, .1, 12), [0xd8372f, 0xf0b13a, 0x2f6fd6, 0x3f9d5a, 0xf4f4f0, 0x7a4a9c][i], .3 + i * .095, .815, Z - .62 - (i % 2) * .09, .5); put(pipe(.055, .16), 0xe4e8ee, .95, .84, Z - .64, .6); for (let i = 0; i < 4; i++) { const m = put(new THREE.CylinderGeometry(.007, .007, .28, 6), 0xc98f5c, .95 + (i - 1.5) * .025, .98, Z - .64, .4); m.rotation.z = (i - 1.5) * .14; }
    for (const [x, a] of [[2.55, .16], [2.42, .24]]) box(.6, .76, .04, a < .2 ? 0xe9dcc4 : 0xd6c6aa, x, .4, Z - .3 - a, .8).rotation.x = -a;
  });
  // 夜の居間。テレビは、古いものと贈ったものを入れ替える
  const TV = {}, screen = paint(320, 180, () => {}), glass = new THREE.MeshBasicMaterial({ map: screen }); let live = null, drawn = 0;
  room('living', ['#8f8a9c', '#6f6a80'], '#5a4d55', '#8a6a52', '#745843', ({ put, box, flat }) => {
    const g = rooms.living, only = (key, f) => { const from = g.children.length; f(); TV[key] = g.children.slice(from); };
    box(3.0, .42, .5, 0x9a6b45, 0, .21, Z - .34, 1); for (let i = 0; i < 3; i++) { box(.92, .3, .02, 0xb07f55, -.97 + i * .97, .2, Z - .6, .6); box(.14, .02, .02, 0x4a3428, -.97 + i * .97, .28, Z - .62, 0); }
    only('old', () => { box(1.0, .8, .5, 0x4b4650, 0, .84, Z - .32, 1); put(new THREE.PlaneGeometry(.76, .57).rotateY(Math.PI), glass, -.06, .87, Z - .576); for (let i = 0; i < 2; i++) put(new THREE.CylinderGeometry(.035, .035, .03, 12).rotateX(Math.PI / 2), 0xb9b3b0, .41, .98 - i * .13, Z - .585, .5); for (const s of [-1, 1]) { const m = put(new THREE.CylinderGeometry(.008, .008, .6, 6), 0xb9c3cf, s * .16, 1.5, Z - .3); m.rotation.z = -s * .55; } });
    only('fresh', () => { box(2.1, 1.22, .07, 0x1b1d26, 0, 1.13, Z - .3, 1); put(new THREE.PlaneGeometry(2.0, 1.125).rotateY(Math.PI), glass, 0, 1.13, Z - .34); box(.7, .05, .28, 0x2a2c36, 0, .45, Z - .3); box(.14, .1, .08, 0x2a2c36, 0, .5, Z - .3); });
    // 窓の外は夜の町
    const view = paint(300, 360, (c, w, h) => { const s = c.createLinearGradient(0, 0, 0, h); s.addColorStop(0, '#1b2550'); s.addColorStop(1, '#5a5a92'); c.fillStyle = s; c.fillRect(0, 0, w, h); c.fillStyle = '#ffe9b0'; for (let i = 0; i < 18; i++) c.fillRect((i * 83) % w, (i * 47) % 160, 3, 3); for (let i = 0; i < 5; i++) { c.fillStyle = '#2a2c50'; c.fillRect(i * 66 - 8, 250 + (i * 31) % 50, 62, h); c.fillStyle = '#ffd98a'; c.fillRect(i * 66 + 10, 285 + (i * 31) % 40, 14, 16); } });
    flat(.95, 1.2, view, -2.25, 1.65, Z - .02); for (const [w, h, x, y] of [[1.09, .07, 0, .63], [1.09, .07, 0, -.63], [.07, 1.3, .51, 0], [.07, 1.3, -.51, 0], [.045, 1.2, 0, 0]]) box(w, h, .07, 0xd8cfc6, -2.25 + x, 1.65 + y, Z - .05, .5);
    // 子どものころの写真と、床の明かり
    for (const [x, y, w, h, bg, col] of [[1.75, 1.78, .5, .38, '#3f8fcb', '#ffffff'], [2.4, 1.55, .36, .46, '#cc6a3f', '#2f6fd6'], [1.85, 1.3, .36, .28, '#74ad4e', '#f0b13a']]) { box(w + .06, h + .06, .03, 0xc9a06a, x, y, Z - .02, .6); flat(w, h, paint(128, 128, (c, a, b) => { c.fillStyle = bg; c.fillRect(0, 0, a, b); c.fillStyle = '#ffdcc0'; c.beginPath(); c.arc(64, 50, 17, 0, 7); c.fill(); c.fillStyle = '#23262e'; c.beginPath(); c.arc(64, 45, 17, Math.PI, 0); c.fill(); c.fillStyle = col; c.fillRect(44, 68, 40, 60); }), x, y, Z - .04); }
    put(pipe(.02, 1.3), 0x4a4048, 2.75, .65, Z - .5, .5); put(new THREE.CylinderGeometry(.13, .22, .28, 18, 1, true), new THREE.MeshBasicMaterial({ color: 0xffdf9e, side: THREE.DoubleSide }), 2.75, 1.4, Z - .5);
    // 低い机と湯のみ
    box(1.5, .05, .6, 0xb07f55, 0, .36, Z - 1.5, 1); for (const s of [-1, 1]) for (const t of [-.2, .2]) box(.05, .34, .05, 0x8a5f3a, s * .66, .17, Z - 1.5 + t); for (const x of [-.35, .3]) put(new THREE.CylinderGeometry(.045, .038, .09, 14), x < 0 ? 0xe58f8a : 0x9fc0d8, x, .43, Z - 1.5, .6);
  });
  // 画面の中の試合。上から見たコートで、2人が打ち合う
  const COLOR = { hard: ['#2a5f98', '#3a86c8'], clay: ['#b85a30', '#d9784a'], grass: ['#4f9139', '#76b84f'] };
  function update(t) {
    if (!live || t - drawn < .06 && t > drawn) return; drawn = t; const c = screen.image.getContext('2d'), [out, inn] = COLOR[live], X = (x, z) => 160 + x * (58 + z * 34), Y = z => 40 + z * 112;
    c.fillStyle = '#20304e'; c.fillRect(0, 0, 320, 40); for (let i = 0; i < 150; i++) { c.fillStyle = ['#e4574a', '#f6f2e8', '#f3b63f', '#4f8fd0'][i % 4]; c.fillRect((i * 37) % 320, 6 + (i * 13) % 26 + Math.sin(t * 3 + i) * 1.2, 4, 5); } c.fillStyle = out; c.fillRect(0, 36, 320, 144);
    const quad = (x0, z0, x1, z1) => { c.beginPath(); c.moveTo(X(x0, z0), Y(z0)); c.lineTo(X(x1, z0), Y(z0)); c.lineTo(X(x1, z1), Y(z1)); c.lineTo(X(x0, z1), Y(z1)); c.closePath(); }; quad(-1, .1, 1, .95); c.fillStyle = inn; c.fill(); c.strokeStyle = '#fff'; c.lineWidth = 2; c.stroke(); quad(-.75, .3, .75, .72); c.stroke(); c.fillStyle = 'rgba(250,250,250,.9)'; c.fillRect(X(-1.1, .46), Y(.46) - 9, X(1.1, .46) - X(-1.1, .46), 3); c.fillStyle = 'rgba(20,30,44,.35)'; c.fillRect(X(-1.1, .46), Y(.46) - 6, X(1.1, .46) - X(-1.1, .46), 8);
    const beat = t / 1.15, n = Math.floor(beat), u = beat - n, spot = i => Math.sin(i * 12.99) * .8, man = (x, z, k, col) => { const px = X(x, z), py = Y(z); c.fillStyle = 'rgba(0,0,0,.25)'; c.beginPath(); c.ellipse(px, py, 9 * k, 3 * k, 0, 0, 7); c.fill(); c.fillStyle = col; c.fillRect(px - 5 * k, py - 21 * k, 10 * k, 13 * k); c.fillStyle = '#23262e'; c.fillRect(px - 5 * k, py - 9 * k, 4 * k, 9 * k); c.fillRect(px + k, py - 9 * k, 4 * k, 9 * k); c.fillStyle = '#e8b48c'; c.beginPath(); c.arc(px, py - 25 * k, 4.6 * k, 0, 7); c.fill(); };
    const far = n % 2 ? 1 : 0, a = spot(n), b = spot(n + 1), at = i => spot(i) + (spot(i + 2) - spot(i)) * Math.min(1, u * .5), top = far ? spot(n) + (spot(n + 2) - spot(n)) * u * .5 : spot(n - 1) + (spot(n + 1) - spot(n - 1)) * (.5 + u * .5), low = far ? spot(n - 1) + (spot(n + 1) - spot(n - 1)) * (.5 + u * .5) : spot(n) + (spot(n + 2) - spot(n)) * u * .5;
    man(top * .9, .08, .8, '#f0b13a'); man(low * .9, 1.0, 1.25, '#ffffff'); const z = far ? .08 + .9 * u : .98 - .9 * u, bx = X((a + (b - a) * u) * .9, z); c.fillStyle = '#eaff5a'; c.beginPath(); c.arc(bx, Y(z) - 12 - 34 * u * (1 - u) * 2, 3.4, 0, 7); c.fill();
    c.fillStyle = 'rgba(12,28,46,.85)'; c.fillRect(10, 146, 92, 24); c.fillStyle = '#fff'; c.font = '900 13px sans-serif'; c.fillText('6  4  5', 40, 163); c.fillStyle = '#eaff5a'; c.fillRect(18, 153, 10, 10); screen.needsUpdate = true;
  }
  const show = (name, { surface = null, fresh = false } = {}) => { live = name === 'living' ? surface : null; for (const [k, l] of Object.entries(TV)) for (const m of l) m.visible = (k === 'fresh') === fresh; for (const [k, g] of Object.entries(rooms)) g.visible = k === name; if (!LIT[name]) return; LIGHT.uLit.value.setRGB(...LIT[name][0]); LIGHT.uShade.value.setRGB(...LIT[name][1]); LIGHT.uRim.value.setRGB(...(name === 'living' ? [.55, .75, 1.25] : [.5, .5, .5])); };
  return { show, update };
}
