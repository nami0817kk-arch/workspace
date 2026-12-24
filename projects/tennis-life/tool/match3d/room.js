// 人と話す部屋。コートの手前に箱を1つ置き、中の物だけ替える。壁は影を落とさない。
import * as THREE from 'three';
import { cel, ink, LIGHT } from './look.js';

const Z = -4.7, X = 3.3, H = 2.75;   // 奥の壁・横の壁・天井
const LIT = { locker: [[1.0, .99, .96], [.66, .66, .82]], clinic: [[1.05, 1.03, .98], [.76, .77, .88]] };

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
  return name => { for (const [k, g] of Object.entries(rooms)) g.visible = k === name; if (!LIT[name]) return; LIGHT.uLit.value.setRGB(...LIT[name][0]); LIGHT.uShade.value.setRGB(...LIT[name][1]); LIGHT.uRim.value.setRGB(.5, .5, .5); };
}
