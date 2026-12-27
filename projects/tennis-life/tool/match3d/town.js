// 育った町の広場。stage 0〜4（12・18・24・30・36歳）で姿が変わる。年月で変わる物と、won（優勝・4大大会）で増える物がある。
// 左がパン屋、右が空き店舗（のちにテニスの店）、あいだの道の奥に町のコート。x は画面の左が＋。
import * as THREE from 'three';
import { cel } from './look.js';
import { people } from './crowd.js';
import { SEASONS } from './base.js';

export const TOWN = ['summer', 'indoor', 'clay', 'opening', 'grass'];   // 見せる季節
const V = (x, y, z) => new THREE.Vector3(x, y, z);

export function buildTown({ g, add, box, rod, ball }, paint, { stage = 0, title = '', street = '', signs = {} }) {
  const flat = m => { m.castShadow = false; return m; }, glow = color => new THREE.MeshBasicMaterial({ color }), leaf = SEASONS[TOWN[stage]].leaf;
  const face = (w, h, map, x, y, z) => flat(add(new THREE.PlaneGeometry(w, h).rotateY(Math.PI), new THREE.MeshBasicMaterial({ map, side: THREE.DoubleSide, transparent: true }), x, y, z, 0));
  const words = (t, w, h, back, ink_, size = .62) => paint(w, h, c => { c.fillStyle = back; c.fillRect(0, 0, w, h); c.fillStyle = ink_; c.textAlign = 'center'; c.textBaseline = 'middle'; let s = h * size; const f = () => c.font = `900 ${s}px "Hiragino Sans","Noto Sans JP","Yu Gothic UI",sans-serif`; f(); while (c.measureText(t).width > w * .9) { s *= .94; f(); } c.fillText(t, w / 2, h * .53); });

  // 石畳
  const stone = paint(512, 512, (c, w) => { c.fillStyle = '#b9ad9c'; c.fillRect(0, 0, w, w); for (let y = 0; y < 8; y++) for (let x = -1; x < 6; x++) { c.fillStyle = ['#cfc4b2', '#c6baa8', '#d6ccbb', '#c0b4a3'][(x * 5 + y * 3 + 8) % 4]; c.fillRect(x * 96 + (y % 2) * 48 + 3, y * 64 + 3, 90, 58); } }); stone.repeat.set(17, 20);
  flat(add(new THREE.PlaneGeometry(34, 40).rotateX(-Math.PI / 2), cel(0xffffff, { map: stone, rim: 0 }), 0, 0, 2, 0));

  const roof = (w, d, h, color, x, y, z) => { const s = new THREE.Shape([new THREE.Vector2(-w / 2, 0), new THREE.Vector2(w / 2, 0), new THREE.Vector2(0, h)]); add(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false }).translate(0, 0, -d / 2), color, x, y, z, 1); };
  const window_ = (x, y, z, lit, box_) => { box(.98, 1.14, .08, 0xffffff, x, y, z, .6); flat(add(new THREE.PlaneGeometry(.8, .96).rotateY(Math.PI), glow(lit ? 0xffe6a8 : 0x9cc3d8), x, y, z - .05, 0)); box(.05, .96, .03, 0xffffff, x, y, z - .06, 0); if (box_) { box(1.0, .18, .24, 0x9a6a48, x, y - .66, z - .14, .5); for (let i = 0; i < 6; i++) ball(.1, [0xf0708a, 0xffd36a, 0xffffff][i % 3], x - .4 + i * .16, y - .53, z - .16, .3); } };
  const awning = (w, a, b, x, y, z) => { const t = paint(512, 64, (c, W_, h) => { for (let i = 0; i < 10; i++) { c.fillStyle = i % 2 ? b : a; c.fillRect(i * W_ / 10, 0, W_ / 10 + 1, h); } }); const m = add(new THREE.BoxGeometry(w, .07, 1.15), cel(0xffffff, { map: t, rim: 0 }), x, y, z, .7); m.rotation.x = -.38; };

  // パン屋。30歳のころに代替わりして、日よけと看板が替わる
  const heir = stage >= 3, old = stage < 2, wall = heir ? 0xfff6e6 : old ? 0xe6d3b4 : 0xf0dfc2;
  box(3.7, 5.6, 4, wall, 2.85, 2.8, 5.2, 1); roof(4.4, 4.6, 1.9, heir ? 0x4d7f9a : 0xa9574a, 2.85, 5.6, 5.2); awning(3.5, heir ? '#3f7f9f' : old ? '#c98274' : '#d8533f', '#fff8ea', 2.85, 2.72, 2.72);
  face(2.5, .56, words(signs.bakery ?? 'パン', 640, 144, heir ? '#2f5f7c' : '#7a4a30', '#fff6e0'), 2.85, 3.5, 3.17);
  flat(add(new THREE.PlaneGeometry(2.0, 1.25).rotateY(Math.PI), glow(0xffe3a0), 3.4, 1.5, 3.16, 0)); box(2.1, .1, .3, 0x9a6a48, 3.4, .84, 3.05, .6); for (let i = 0; i < 7; i++) ball(.13, [0xd99a4e, 0xc7803a, 0xe6b469][i % 3], 2.65 + i * .25, .99, 3.0, .4).scale.set(1.2, .7, .9);
  box(.95, 2.05, .08, heir ? 0x2f5f7c : 0x7a4a30, 1.65, 1.02, 3.17, .7); flat(add(new THREE.PlaneGeometry(.6, .8).rotateY(Math.PI), glow(0xffe9b8), 1.65, 1.35, 3.11, 0));
  for (const x of [2.0, 3.7]) window_(x, 4.6, 3.18, stage !== 0, stage >= 2);
  rod(.13, 1.0, 0x9aa2aa, 3.7, 7.1, 5.4, .6);

  // 右の店。初めは閉まったまま。24歳のころ、テニスの店になる
  const open = stage >= 2;
  box(3.7, 5.0, 4, open ? 0xdbe8e4 : 0xc9c2b4, -2.95, 2.5, 6.0, 1); roof(4.4, 4.6, 1.7, open ? 0x3f7a5a : 0x77706a, -2.95, 5.0, 6.0);
  if (open) {
    awning(3.5, '#3f8f6a', '#fff8ea', -2.95, 2.66, 3.52); face(2.7, .56, words(signs.shop ?? 'テニスの店', 640, 144, '#2f5f4a', '#fff6e0'), -2.95, 3.3, 3.97);
    flat(add(new THREE.PlaneGeometry(2.1, 1.35).rotateY(Math.PI), glow(0xfff0c4), -3.4, 1.5, 3.96, 0)); for (let i = 0; i < 4; i++) { const r = add(new THREE.TorusGeometry(.16, .02, 8, 24).scale(.8, 1.1, 1), [0xd8372f, 0x2f6fd6, 0xf0b13a, 0x2f8f7a][i], -2.75 - i * .42, 1.72, 3.88, .4); r.rotation.z = .1; rod(.018, .3, 0x3a2f34, -2.75 - i * .42, 1.4, 3.88, .3); }
    box(.95, 2.05, .08, 0x2f5f4a, -1.7, 1.02, 3.97, .7); for (const x of [-3.7, -2.2]) window_(x, 4.2, 3.98, true, stage >= 3);
  } else {
    const shut = paint(256, 256, c => { c.fillStyle = stage ? '#8f8a84' : '#a39c92'; c.fillRect(0, 0, 256, 256); for (let y = 0; y < 256; y += 14) { c.fillStyle = 'rgba(50,44,44,.28)'; c.fillRect(0, y, 256, 4); } for (let i = 0; i < 18; i++) { c.fillStyle = 'rgba(140,80,46,.32)'; c.fillRect((i * 97) % 256, (i * 53) % 256, 7, 22); } }); face(3.0, 2.3, shut, -2.95, 1.2, 3.97);
    if (stage) face(.7, .5, words(signs.wanted ?? '借り手募集', 256, 180, '#fffdf4', '#a33a30', .3), -2.4, 1.5, 3.94); for (const x of [-3.7, -2.2]) window_(x, 4.0, 3.98, false, false);
  }
  // 奥の家なみ
  for (const [x, z, w, h, c, r] of [[7.6, 9, 4.4, 4.6, 0xf1e4cd, 0x5c6f8a], [-7.8, 9, 4.4, 5.2, 0xefdcc0, 0x7a6254], [5.4, 19, 4.6, 4.4, 0xdfe3e4, 0xa9574a], [-5.6, 20, 4.6, 5, 0xf4ead9, 0x4d6f73]]) { box(w, h, 4, c, x, h / 2, z, .8); roof(w + .7, 4.6, 1.7, r, x, h, z); }

  // 奥のコート。さびた金網が、塗り直される
  const good = stage >= 2, wire = paint(64, 64, c => { c.strokeStyle = good ? '#eaf2ee' : '#93806f'; c.lineWidth = 5; for (const [a, b, d, e] of [[0, 32, 32, 0], [32, 0, 64, 32], [64, 32, 32, 64], [32, 64, 0, 32]]) { c.beginPath(); c.moveTo(a, b); c.lineTo(d, e); c.stroke(); } }); wire.repeat.set(26, 8);
  flat(add(new THREE.PlaneGeometry(9, 12).rotateX(-Math.PI / 2), cel(good ? 0x3f86bd : 0x8d9aa0, { rim: 0 }), 0, .02, 21, 0)); for (const x of [-1.7, 1.7]) flat(add(new THREE.PlaneGeometry(.09, 12).rotateX(-Math.PI / 2), glow(0xffffff), x, .04, 21, 0));
  flat(add(new THREE.PlaneGeometry(9, 2.6).rotateY(Math.PI), new THREE.MeshBasicMaterial({ map: wire, transparent: true, side: THREE.DoubleSide, opacity: .9 }), 0, 1.3, 14.6, 0)); for (let i = 0; i < 6; i++) rod(.05, 2.7, good ? 0x3f8f6a : 0x9a6a4a, -4.5 + i * 1.8, 1.35, 14.6, .5); box(9, .07, .07, good ? 0x3f8f6a : 0x9a6a4a, 0, 2.65, 14.6, .4);
  const n = [1, 1, 3, 5, 7][stage], kids = people(Array.from({ length: n }, (_, i) => ({ p: V((((i * 5) % 7) - 3) * .42 / .8, .3, (16.4 + (i % 3) * 1.5) / .8), turn: i % 2 ? Math.PI : Math.PI - .5 })), true, 'stand', 'stand'); kids.scale.setScalar(.8); g.add(kids);

  // 広場の木。苗木から、屋根をこえる大きさへ
  const k = [.28, .48, .74, 1.0, 1.22][stage], tx = .05, tz = 9.6; rod(.13 * k + .03, 3.6 * k, 0x7d5b45, tx, 1.8 * k, tz, .7, .26 * k + .03); for (const [x, y, z, r] of [[0, 4.4, 0, 1.5], [1.2, 3.8, .2, 1.05], [-1.2, 3.9, -.2, 1.1], [.4, 5.5, .1, 1.1], [-.6, 5.2, .1, 1.0]]) add(new THREE.IcosahedronGeometry(r * k, 2), leaf, tx + x * k, y * k, tz + z * k, .8);
  if (stage < 2) for (const s of [-.4, .4]) rod(.03, 1.5, 0xb98f5e, tx + s, .75, tz - .1, .4); else { rod(1.15, .42, 0xc9bca8, tx, .21, tz, .8, 1.25); }

  // 街灯・ベンチ・自転車
  for (const x of [1.0, -1.15]) { const lamp = stage >= 1; rod(.05, 3.1, lamp ? 0x34485a : 0x8a8078, x, 1.55, 3.0 + (x < 0 ? .6 : 0), .6, .07); ball(.17, glow(lamp ? 0xfff0c0 : 0xd8d2c4), x, 3.2, 3.0 + (x < 0 ? .6 : 0), .6); }
  box(1.5, .08, .4, stage >= 2 ? 0x4d7f9a : 0xa07a52, 2.5, .46, .7, .7); box(1.5, .36, .06, stage >= 2 ? 0x4d7f9a : 0xa07a52, 2.5, .76, .9, .7); for (const x of [1.9, 3.1]) box(.07, .44, .36, 0x4a4e58, x, .22, .72, .5);
  if (stage >= 4) for (const [x, z] of [[-2.0, 1.5], [-3.2, 2.0]]) { rod(.42, .05, 0xffffff, x, .74, z, .6); rod(.03, .72, 0x5b6774, x, .37, z, .4); add(new THREE.ConeGeometry(.95, .4, 10), 0xf6f1e6, x, 2.3, z, .7); rod(.03, 1.6, 0xffffff, x, 1.5, z, .4); for (const s of [-.6, .6]) box(.34, .44, .34, 0x3f8f6a, x + s, .22, z + .1, .5); }

  // ここからは、成し遂げたことで増える物
  if (title) { const m = words(title, 1024, 150, '#fffaf0', '#c8382c', .66), b = new THREE.PlaneGeometry(4.5, .66, 18, 1), p = b.attributes.position; for (let i = 0; i < p.count; i++) p.setY(i, p.getY(i) + (p.getX(i) / 2.25) ** 2 * .22); b.rotateY(Math.PI); flat(add(b, new THREE.MeshBasicMaterial({ map: m, side: THREE.DoubleSide }), 0, 4.15, 2.3, 0)); for (let i = 0; i < 15; i++) { const u = i / 14 * 2 - 1; const f = add(new THREE.ConeGeometry(.13, .26, 3).rotateX(Math.PI), [0xe4574a, 0xf0b13a, 0x3f8fcb][i % 3], u * 3.2, 4.85 + u * u * .4, 2.25, 0); f.castShadow = false; } }
  if (street) { rod(.05, 2.5, 0x34485a, -.72, 1.25, -1.9, .6); face(1.35, .34, words(street, 512, 130, '#24507c', '#ffffff', .6), -.72, 2.42, -1.97); }
}
