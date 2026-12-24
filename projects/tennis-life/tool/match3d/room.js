// 人と話す部屋。コートの手前に箱を1つ置き、中の物だけ替える。壁は影を落とさない。
import * as THREE from 'three';
import { cel, ink, LIGHT } from './look.js';

const Z = -4.7, X = 3.3, H = 2.75;   // 奥の壁・横の壁・天井
const LIT = { locker: [[1.0, .99, .96], [.66, .66, .82]], clinic: [[1.05, 1.03, .98], [.76, .77, .88]], home: [[1.08, 1.0, .90], [.80, .72, .78]] };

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
  return name => { for (const [k, g] of Object.entries(rooms)) g.visible = k === name; if (!LIT[name]) return; LIGHT.uLit.value.setRGB(...LIT[name][0]); LIGHT.uShade.value.setRGB(...LIT[name][1]); LIGHT.uRim.value.setRGB(.5, .5, .5); };
}
