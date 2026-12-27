// 3D の選手。体・顔・髪は VRoid の公式モデル（CC0）から people.py で、足の運びは UAL（CC0）から gait.py で作った。
// 骨は素の姿勢で回転なしなので、計算は全部「根元から見た向き」で行い、最後に親からの向きへ直す。
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { clone as cloneSkinned } from 'three/addons/utils/SkeletonUtils.js';
import people from './people.glb';
import women from './women.glb';
import gait from './gait.json';
import sewn from './fine.glb';
import { cel, ink, clamp, smooth } from './look.js';
import { HEM } from './wear.js';
import { eyeFine, hairShadow, stencil, sculpt } from './fine.js';
import { sample, STROKE, PLANT, HAND } from './pose.js';

const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), Q = () => new THREE.Quaternion(), UP = V(0, 1, 0), _m = new THREE.Matrix4();
const about = (x, y, z, a) => Q().setFromAxisAngle(V(x, y, z), a);
// a を x 軸、b の側を y 軸とする向き
const frame = (a, b) => { const x = a.clone().normalize(), z = x.clone().cross(b).normalize(); return Q().setFromRotationMatrix(_m.makeBasis(x, z.clone().cross(x), z)); };

// 体の元。at は男性の顔から見た、顔の場所の差（しわと年齢の直しを同じ寸法で書くため）
const KITS = {};
async function read(name, glb, at) { const kit = KITS[name] = await new GLTFLoader().parseAsync(glb.slice().buffer, ''); kit.mesh = {}; kit.at = at; kit.scene.traverse(o => { if (o.isSkinnedMesh) kit.mesh[o.name] = o; }); }
export async function loadKit() {
  await read('man', people, V()); await read('woman', women, V(0, .1575, -.0165)); const { mesh } = KITS.man;
  // 仕立てた服。骨は同じ並びなので、そのまま着せる
  const cut_ = await new GLTFLoader().parseAsync(sewn.slice().buffer, ''), old = mesh.shirt; cut_.scene.traverse(o => { if (!o.isMesh) return; const g = o.geometry, p = g.attributes._pat, w = new Float32Array(p.count); if (o.name === 'shirtFine') for (let i = 0; i < p.count; i++) w[i] = smooth(1.2 - p.getY(i) * 2, 0, .3) * .8; if (o.name === 'shortsFine') for (let i = 0; i < p.count; i++) w[i] = smooth(.9 - p.getY(i) * 2, 0, .27) * .7; g.setAttribute('_sway', new THREE.BufferAttribute(w, 1));
    const m = new THREE.SkinnedMesh(g, old.material); m.name = o.name; m.bind(old.skeleton, old.bindMatrix); old.parent.add(m); mesh[m.name] = m; });
  for (const n of ['face', ...EYES]) mesh[n].userData.near = moved(mesh[n].geometry, v => sculpt(v, n));
  // 刈り込んだ髪。前髪と横を縮めて、額と耳を出す
  const crop = mesh.hairSpiky.clone(); crop.name = 'hairCrop'; crop.geometry = moved(mesh.hairSpiky.geometry, v => {
    const front = smooth(v.z, .01, .06), line = 1.700 - .078 * (1 - front); if (v.y < line) { v.y = line + (v.y - line) * (.30 - .02 * (1 - front)); v.z -= .012 * front; }
    v.x *= .95;
  }); mesh.hairSpiky.parent.add(crop);
  // 大人の顔。目を細く、鼻を高く、あごを長く広くする
  for (const n of ['face', ...EYES]) KITS.man.mesh[n].userData.old = moved(mesh[n].geometry, v => {
    v.y -= (v.y - 1.603) * .20 * Math.exp(-(((v.y - 1.603) / .026) ** 2)); if (n === 'brow') v.y = 1.632 + (v.y - 1.632) * 1.7 - .005 + (.045 - Math.abs(v.x)) * .10;
    const d = 1.585 - v.y; if (d > 0) { v.y -= d * .14; v.x *= 1 + .13 * smooth(d, .02, .06) * smooth(Math.abs(v.x), .012, .05); } if (n === 'face') v.z += .007 * Math.exp(-((v.x / .010) ** 2) - (((v.y - 1.572) / .016) ** 2));
  });
  // 女性の大人の顔。目を細く、頬とあごをひと回り長くする
  bob(KITS.woman, -.1575);
  const { at, mesh: w } = KITS.woman; for (const n of ['face', ...EYES]) w[n].userData.old = moved(w[n].geometry, v => {
    v.add(at); v.y -= (v.y - 1.606) * .26 * Math.exp(-(((v.y - 1.606) / .028) ** 2)); if (n === 'brow') v.y -= .003;
    const d = 1.585 - v.y; if (d > 0) { v.y -= d * .12; v.x *= 1 + .07 * smooth(d, .02, .06) * smooth(Math.abs(v.x), .012, .05); } if (n === 'face') v.z += .005 * Math.exp(-((v.x / .009) ** 2) - (((v.y - 1.572) / .014) ** 2)); v.sub(at);
  });
}
function bob(kit, dy) { const o = kit.mesh.hairShort, c = o.clone(); c.name = 'hairBob'; c.geometry = moved(o.geometry, v => { const top = 1.764 + dy; if (v.y > top) v.y = top + (v.y - top) * .12; const low = 1.625 + dy - v.y; if (low > 0) { const k = 1 - .75 * smooth(v.z, .05, .10); v.y -= low * .62 * k; v.x *= 1 - .10 * smooth(low, .05, .12); } }); o.parent.add(c); kit.mesh.hairBob = c; }
function moved(g, f) { const o = g.clone(), p = o.attributes.position = g.attributes.position.clone(), v = V(); for (let i = 0; i < p.count; i++) { f(v.fromBufferAttribute(p, i)); p.setXYZ(i, v.x, v.y, v.z); } return o; }

function racket(color) {
  const g = new THREE.Group(), line = ink(.8), dark = cel(0x20262e), body = cel(color);
  const add = (geo, mat) => { const m = new THREE.Mesh(geo, mat); m.castShadow = true; g.add(m, new THREE.Mesh(geo, line)); };
  // +Y が先。原点は握る所
  add(new THREE.CylinderGeometry(.0165, .0185, .2, 10).translate(0, .02, 0), cel(0xf6f6f2)); add(new THREE.CylinderGeometry(.021, .021, .018, 10).translate(0, -.085, 0), dark);
  class Oval extends THREE.Curve { getPoint(t) { const a = t * Math.PI * 2; return V(Math.sin(a) * .128, .44 - Math.cos(a) * .172, 0); } }
  class Bumper extends THREE.Curve { getPoint(t) { const a = Math.PI * (.62 + .76 * t); return V(Math.sin(a) * .13, .44 - Math.cos(a) * .174, 0); } }
  add(new THREE.TubeGeometry(new Oval(), 48, .0122, 8, true), body); add(new THREE.TubeGeometry(new Bumper(), 24, .0136, 8), dark);
  for (const s of [-1, 1]) add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([V(0, .11, 0), V(s * .014, .17, 0), V(s * .07, .3, 0)]), 10, .0108, 8), body);
  const c = document.createElement('canvas'); c.width = c.height = 256; const x = c.getContext('2d'); x.strokeStyle = '#fffef4'; x.lineWidth = 2.4;
  for (let i = 8; i < 256; i += 15) { x.beginPath(); x.moveTo(i, 0); x.lineTo(i, 256); x.moveTo(0, i); x.lineTo(256, i); x.stroke(); }
  const t = new THREE.CanvasTexture(c); t.anisotropy = 8;
  const s = new THREE.Mesh(new THREE.CircleGeometry(1, 40), new THREE.MeshBasicMaterial({ map: t, transparent: true, side: THREE.DoubleSide, opacity: .85, depthWrite: false })); s.scale.set(.12, .165, 1); s.position.y = .44; g.add(s);
  g.userData.body = body; return g;
}

// ── 骨 ──
const S = n => 'J_Bip_' + n, HIPS = S('C_Hips'), SPINE = [S('C_Spine'), S('C_Chest'), S('C_UpperChest')], NECK = S('C_Neck'), HEAD = S('C_Head');
const CLIP = Object.fromEntries(Object.entries(gait.clips).map(([k, c]) => [k, { ...c, n: c.rot.length }]));
// 焼いておいた走りの、位相 ph のときの向き。w だけ混ぜる
function gaitAt(name, ph, into, w) {
  const c = CLIP[name], x = ((ph % 1) + 1) % 1 * c.n, i = Math.floor(x) % c.n, j = (i + 1) % c.n, u = x - Math.floor(x), q = Q(), r = Q();
  const read = (o, row, k) => o.set(row[k * 4], row[k * 4 + 1], row[k * 4 + 2], row[k * 4 + 3]).normalize();
  gait.bones.forEach((n, k) => { read(q, c.rot[i], k).slerp(read(r, c.rot[j], k), u); into.q[n].slerp(q, w); });
  into.hip.lerp(V(...c.hip[i]).lerp(V(...c.hip[j]), u), w);
}
// 根元 A から目標へ、bend の側へ曲げて届かせる。中と先の向きも返す
function reach(A, l1, l2, goal, bend) {
  const dir = goal.clone().sub(A), d = clamp(dir.length(), Math.abs(l1 - l2) + .02, (l1 + l2) * .998); dir.normalize();
  const k = Math.acos(clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)), side = bend.clone().addScaledVector(dir, -bend.dot(dir)).normalize();
  const mid = A.clone().addScaledVector(dir, Math.cos(k) * l1).addScaledVector(side, Math.sin(k) * l1), end = A.clone().addScaledVector(dir, d);
  return { d1: mid.clone().sub(A).normalize(), d2: end.sub(mid).normalize(), side };
}
const FACES = ['focus', 'grit', 'shout', 'joy', 'regret', 'blink', 'talk', 'warm', 'worry', 'surprise', 'grin'], EYES = ['white', 'iris', 'shine', 'mouth', 'line', 'lash', 'brow'];
const BASE = { skin: 0xffffff, hair: 0x3a3b52, style: 'hairShort', shirt: 0xffffff, trim: 0x2f6fd6, shorts: 0x26324a, shoe: 0xffffff, band: 0xffffff, eye: 0xffffff, frame: 0xd8372f, gear: null, gearColor: 0xffffff, build: [1, 1], calm: 'focus', wear: 'kit', sex: 'man', apron: null, head: 1, aged: 0, lids: 0, kind: 0, hand: 1 };
// 髪型ごとの部品
const HAIRS = { hairShort: ['hairShort'], hairBob: ['hairBob'], hairSpiky: ['hairSpiky'], hairCrop: ['hairCrop'], hairBack: ['hairBack'], hairPony: ['hairFront', 'hairPony'], hairLow: ['hairFront', 'hairLow'] };
// 服ごとに見せる部品
const WEAR = { kit: ['skin', 'band', 'sock', 'shirt', 'collar', 'shorts'], fine: ['skin', 'band', 'sock', 'shirtFine', 'shortsFine', 'collarFine', 'buttonFine'], jacket: ['hands', 'jacket', 'pants'], knit: ['hands', 'jacket', 'pants'] };

// 若い顔と大人の顔のあいだ
function aging(a, b, k) { if (!k) return a; if (k === 1) return b; const p = a.attributes.position, q = b.attributes.position, u = V(); let i = 0; return moved(a, v => { v.lerp(u.fromBufferAttribute(q, i++), k); }); }
export class Player {
  constructor(look = {}) {
    this.look = { ...BASE, ...look }; this.root = new THREE.Group(); const kit = this.kit = KITS[this.look.sex], s = cloneSkinned(kit.scene); this.root.add(s);
    this.B = {}; const mesh = this.mesh = {}; s.traverse(o => { if (o.isBone) this.B[o.name] = o; else if (o.isSkinnedMesh) mesh[o.name] = o; });
    this.list = []; this.B[HIPS].traverse(b => { if (b.isBone) this.list.push(b); });
    this.off = {}; this.up = {}; this.rest = {}; this.W = {}; this.P = {};
    for (const b of this.list) { const n = b.name, p = b === this.B[HIPS] ? null : b.parent.name; this.up[n] = p; this.off[n] = b.position.clone(); this.rest[n] = b.position.clone().add(p ? this.rest[p] : V()); this.W[n] = Q(); this.P[n] = V(); }
    this.size = this.rest[HEAD].y / 1.545;     // 背の比。身ぶりの手の場所に掛ける
    this.G = { q: Object.fromEntries(gait.bones.map(n => [n, Q()])), hip: V() };
    const hs = this.hairSway = { value: V() }, cs = this.clothSway = { value: V() }, cut = this.cut = { value: 9 }, L = this.look, M = this.mat = {}, tex = n => kit.mesh[n]?.material.map ?? KITS.man.mesh[n].material.map;
    const skin = [1.1, .92, .92], white = [1.05, 1.05, 1.1], hair = { side: THREE.DoubleSide, sway: hs, cut, shade: [.8, .8, .95], bias: .12, rim: .8 };
    this.aged = { value: 0 }; this.fine = { value: 0 }; this.tint = { value: new THREE.Color(0x3f63c8) }; Object.assign(hair, { fine: this.fine, head: this.rest[HEAD].clone() }); M.face = cel(L.skin, { aged: this.aged, at: kit.at, map: tex('face'), shade: [1.24, 1.03, 1.0], bias: -.34, soft: .05, rim: .25, fine: this.fine, flush: .5 }); M.skin = cel(L.skin, { map: tex('skin'), shade: skin, rim: .4 });
    const lady = kit === KITS.woman, fit = lady ? V(1.10, 1.094, .0125) : V(1, 1, 0), hem = n => HEM[n] ? (HEM[n] - fit.z) / fit.y : 0;
    M.hands = M.skin; M.shoe = cel(L.shoe, { map: tex('shoe'), cloth: true, trim: L.trim, side: THREE.DoubleSide, shade: white });
    for (const n of ['shirt', 'shorts', 'jacket', 'knit', 'pants']) M[n] = cel(L[n] ?? 0xffffff, { wear: n, fit, soft: .09, trim: L.trim, side: THREE.DoubleSide, sway: cs, sink: n === 'shorts' || n === 'pants' ? .06 : 0, shade: white });
    if (mesh.shirtFine) { const o = { fit, sewn: true, soft: .62, bias: .12, side: THREE.DoubleSide, sway: cs, shade: white, trim: L.trim }; M.shirtFine = cel(L.shirt, { ...o, wear: 'shirt' }); M.shortsFine = cel(L.shorts, { ...o, wear: 'shorts', sink: .03 }); M.collarFine = cel(L.trim, { ...o, sway: null, wear: 'collar', trim: L.shirt }); M.buttonFine = cel(0xf6f3ea, { ...o, sway: null, wear: 'button' }); }
    M.collar = cel(L.trim, { side: THREE.DoubleSide, shade: white }); M.sock = cel(0xffffff, { shade: white }); M.band = cel(L.band, { shade: white });
    M.hairShort = M.hairBob = M.hairSpiky = M.hairCrop = cel(L.hair, { ...hair, map: tex('hairShort') }); M.hairBack = cel(L.hair, { ...hair, map: tex('hairBack'), alphaTest: .5 });
    if (mesh.hairFront) { M.hairFront = M.hairPony = M.hairLow = cel(L.hair, { ...hair, map: tex('hairFront') }); M.apron = cel(0xffffff, { side: THREE.DoubleSide, sway: cs, shade: white }); }
    EYES.forEach((n, i) => { M[n] = new THREE.MeshBasicMaterial({ map: tex(n), color: n === 'line' || n === 'lash' ? 0x3d2c36 : 0xffffff, transparent: true, depthWrite: n === 'white' || n === 'mouth', alphaTest: n === 'mouth' ? .5 : .02 }); if (n === 'white' || n === 'iris' || n === 'mouth') eyeFine(M[n], n, this.fine, this.tint); mesh[n].renderOrder = 2 + i; });
    stencil(M.face, 1); for (const n in M) if (n.startsWith('hair')) stencil(M[n], 0); this.shades = {}; const dark = hairShadow();
    for (const [n, o] of Object.entries(mesh)) {
      const eye = EYES.includes(n), hairy = n.startsWith('hair'); o.material = M[n]; o.frustumCulled = false; o.castShadow = !eye && n !== 'face'; o.receiveShadow = !eye && !hairy && n !== 'face';
      if (eye || n === 'band' || n === 'buttonFine') continue;
      if (hairy && n !== 'hairBack') { const x = this.shades[n] = new THREE.SkinnedMesh(o.geometry, dark); x.renderOrder = 2.5; x.frustumCulled = false; x.visible = false; x.bind(o.skeleton, o.bindMatrix); o.parent.add(x); }
      const x = new THREE.SkinnedMesh(o.geometry, ink(n === 'face' ? .8 : hairy ? .75 : 1, { sway: hairy ? hs : ['shirt', 'shorts', 'jacket', 'pants', 'apron', 'shirtFine', 'shortsFine'].includes(n) ? cs : null, sink: n === 'shortsFine' ? .03 : n === 'shorts' || n === 'pants' ? .06 : 0, cut: hairy ? cut : null, hem: hem(n) })); x.morphTargetInfluences = o.morphTargetInfluences; x.morphTargetDictionary = o.morphTargetDictionary;
      x.frustumCulled = false; x.bind(o.skeleton, o.bindMatrix); o.parent.add(x); o.userData.ink = x;
    }
    // 上着の立ち襟。首の後ろが高く、前は開く
    { const U = S('C_UpperChest'), o = this.rest[U], [r, z0, y0, y1] = lady ? [.076, -.010, 1.336, 1.372] : [.0675, -.004, 1.466, 1.510], p = [], idx = [], N = 28, R_ = 4, gap = v => .13 + .10 * v;
      for (let j = 0; j <= R_; j++) for (let i = 0; i <= N; i++) { const v = j / R_, a = gap(v) + (Math.PI * 2 - gap(v) * 2) * i / N, k = (1 - Math.cos(a)) / 2, rr = r * (1 + .10 * v * v + .02 * (1 - v)); p.push(Math.sin(a) * rr - o.x, y0 + (y1 - y0) * k + v * (.016 + .032 * smooth(Math.sin(a / 2), .06, .55)) - .004 - o.y, Math.cos(a) * rr * 1.04 + z0 + .010 * (1 - k) - o.z); }
      for (let j = 0; j < R_; j++) for (let i = 0; i < N; i++) { const a = j * (N + 1) + i; idx.push(a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1); }
      const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setIndex(idx); g.computeVertexNormals(); const m = this.stand = new THREE.Mesh(g, M.stand = cel(0xffffff, { shade: white })); m.add(new THREE.Mesh(g, M.lining = cel(0xffffff, { shade: [.8, .8, .9], side: THREE.BackSide })), new THREE.Mesh(g, ink(.9))); m.castShadow = true; this.B[U].add(m); }
    // こめかみと頬を伝う汗
    const wet = new THREE.MeshBasicMaterial({ color: 0xf2faff, transparent: true, opacity: .92 }), drop = new THREE.SphereGeometry(.0034, 8, 6).scale(1, 1.6, .8); this.drops = [[.055, .032], [-.050, .034], [-.063, .026]].map(([x, y]) => { const path = this.cheek(x, y); const m = new THREE.Mesh(drop, wet); m.add(new THREE.Mesh(drop, ink(.35, { color: 0x6f9fc4 }))); m.userData.path = path; m.visible = false; this.B[HEAD].add(m); return m; });
    if (kit === KITS.woman) { const g = new THREE.BoxGeometry(.012, .145, .07), m = this.handset = new THREE.Mesh(g, cel(0x3a4658)); m.add(new THREE.Mesh(g, ink(.6))); m.position.set(.1, .05, .05); m.rotation.set(-.35, 0, -.12); this.B[HEAD].add(m); }
    this.racket = racket(L.frame); this.root.add(this.racket); this.paint(L);
    Object.assign(this, { form: 'fore', dy: 0, pos: this.root.position, face: 0, dir: 0, speed: 0, kind: 'fore', t: 9, w: 0, wl: 0, ph: 0, idle: Math.random() * 9, mood: 'focus', hop: 9, eyes: null, feet: {}, gaze: 0, yaw: 0, pitch: 0, blinkAt: 1, say: 0, mix: 1 });
    this.feel = Object.fromEntries(FACES.map(n => [n, 0])); this.lag = { hair: { v: V() }, cloth: { v: V() } };
  }
  // 顔の表面を (x, y) から下へたどった道。頭の骨から見た位置で返す
  cheek(x, y) {
    const p = this.mesh.face.geometry.attributes.position, h = this.rest[HEAD], out = [];
    for (let k = 0; k < 7; k++) { const at = y - k * .009, hits = []; for (let i = 0; i < p.count; i++) { const d = Math.hypot(p.getX(i) - h.x - x, p.getY(i) - h.y - at), z = p.getZ(i) - h.z; if (d < .016 && z > .01) hits.push([1 / (d + .002) ** 2, z]); } if (!hits.length) break; const w = hits.reduce((s, q) => s + q[0], 0); out.push(V(x, at, hits.reduce((s, q) => s + q[0] * q[1], 0) / w + .003)); }
    return out;
  }
  // 鉢巻き・帽子・つば。髪の外側を測って、その上にかぶせる
  gear(kind, color) {
    for (const m of this.worn ?? []) m.removeFromParent(); this.worn = []; this.cut.value = 9; if (!kind) return;
    const h = this.rest[HEAD], N = 32, cz = .0, y0 = kind === 'cap' ? .135 : .128, tilt = kind === 'band' ? .02 : .012, rise = a => y0 + Math.cos(a) * tilt, far = new Array(N).fill(0);
    for (const n of [this.look.style, 'hairBack', 'face']) { const p = this.mesh[n].geometry.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i) - h.x, z = p.getZ(i) - h.z - cz, a = Math.atan2(x, z), k = (Math.round(a / Math.PI / 2 * N) + N) % N; if (Math.abs(p.getY(i) - h.y - rise(a)) < .022) far[k] = Math.max(far[k], Math.hypot(x, z)); } }
    // とがった毛先に引っぱられないよう、まわりとならす
    const mid = i => { const q = [-2, -1, 0, 1, 2].map(k => far[(i + k + N) % N]).filter(Boolean).sort((a, b) => a - b); return q[q.length >> 1] ?? .1; }; let r = far.map((_, i) => mid(i)); for (let k = 0; k < 3; k++) r = r.map((v, i) => (r[(i + N - 1) % N] + v * 2 + r[(i + 1) % N]) / 4);
    const R = a => { const u = ((a / Math.PI / 2 * N) % N + N) % N, i = Math.floor(u); return r[i] + (r[(i + 1) % N] - r[i]) * (u - i); }, at = (a, up, k) => V(Math.sin(a) * R(a) * k, rise(a) + up, Math.cos(a) * R(a) * k + cz), M = 48;
    const mat = cel(color, { side: THREE.DoubleSide, shade: [1.05, 1.05, 1.1] }), put = (rows, cols, f) => {
      const p = [], idx = []; for (let j = 0; j <= rows; j++) for (let i = 0; i <= cols; i++) p.push(...f(i / cols, j / rows).toArray()); for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { const a = j * (cols + 1) + i; idx.push(a, a + 1, a + cols + 1, a + 1, a + cols + 2, a + cols + 1); }
      const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setIndex(idx); g.computeVertexNormals(); const m = new THREE.Mesh(g, mat); m.castShadow = true; m.add(new THREE.Mesh(g, ink(.8))); this.B[HEAD].add(m); this.worn.push(m);
    };
    if (kind === 'cap') { this.cut.value = h.y + y0 - .012; put(10, M, (u, v) => { const t = v * Math.PI / 2; return at(u * Math.PI * 2, -.014 + Math.sin(t) * .1, 1.03 * Math.cos(t) ** .7 + .0001); }); }
    else put(3, M, (u, v) => at(u * Math.PI * 2, -.017 + v * .034, 1.03 + .035 * Math.sin(v * Math.PI)));
    if (kind !== 'band') put(5, 20, (u, v) => { const a = (u - .5) * 1.9, e = at(a, -.012, 1.03); return e.add(V(0, -.022 * v - .03 * v * (a / .95) ** 2, .085 * v * Math.max(0, Math.cos(a * 1.5)) ** .6)); });
  }
  // 相手ごとに髪型と色を替える
  paint(look) {
    const L = Object.assign(this.look, { wear: 'kit', head: 1, collar: null, apron: null, aged: 0, lids: 0, kind: 0 }, look), M = this.mat, coat = L.wear !== 'kit';
    const fine = this.fine.value > 0, on = fine && !coat && this.mesh.shirtFine ? 'fine' : L.wear; if (fine) this.tint.value.set(L.eye === 0xffffff ? 0x3f63c8 : L.eye);
    for (const [k, names] of Object.entries(WEAR)) if (k !== on) for (const n of names) this.wearing(n, false); for (const n of WEAR[on]) this.wearing(n, true); this.wearing('apron', !!L.apron); if (L.apron && M.apron) M.apron.color.set(L.apron);
    this.racket.visible = !coat; this.aged.value = Math.max(0, L.aged * 1.6 - .6); this.B[HEAD].scale.setScalar(L.head); this.stand.visible = L.wear === 'jacket'; if (coat) this.mesh.jacket.material = M[L.wear]; if (coat) { M.stand.color.set(L.jacket); M.lining.color.set(L.trim); M.jacket.color.set(L.jacket); M.knit.color.set(L.jacket); M.pants.color.set(L.pants); for (const n of ['jacket', 'knit', 'pants']) M[n].userData.uTrim.value.set(L.trim); }
    for (const n of ['face', ...EYES]) { const k = this.kit.mesh[n], g = aging(fine && k.userData.near || k.geometry, k.userData.old, L.aged); this.mesh[n].geometry = g; const x = this.mesh[n].userData.ink; if (x) x.geometry = g; }
    for (const n of Object.keys(this.mesh)) if (n.startsWith('hair')) { const on = HAIRS[L.style].includes(n); this.mesh[n].visible = on || n === 'hairBack'; this.mesh[n].userData.ink.visible = on; if (this.shades[n]) this.shades[n].visible = on && fine; }
    for (const [n, k] of Object.entries({ face: 'skin', skin: 'skin', collar: 'trim', shirt: 'shirt', shorts: 'shorts', shoe: 'shoe', band: 'band', hairShort: 'hair', hairBack: 'hair', hairFront: 'hair', brow: 'hair', iris: 'eye', shirtFine: 'shirt', shortsFine: 'shorts', collarFine: 'trim' })) if (M[n]) M[n].color.set(L[k]);
    if (M.collarFine) { if (L.collar) M.collarFine.color.set(L.collar); M.shirtFine.userData.uTrim.value.set(L.trim); M.shortsFine.userData.uTrim.value.set(L.trim); M.collarFine.userData.uTrim.value.set(L.shirt); }
    if (L.collar) M.collar.color.set(L.collar); for (const n of ['shirt', 'shorts', 'shoe']) M[n].userData.uTrim.value.set(L.trim); this.racket.userData.body.color.set(L.frame); this.hand = L.hand; this.tall = L.build[1] * this.size; this.root.scale.set(L.build[0] * L.hand, L.build[1], L.build[0]); this.gear(L.gear, L.gearColor);
  }
  // 近くで映る場面だけ、細かい形と塗りに替える
  refine(on) { on = on && !!this.mesh.shirtFine ? 1 : 0; if (this.fine.value === on) return; this.fine.value = on; const { wear, collar, apron, head, aged, lids, kind } = this.look, k = this.kind; this.paint({ wear, collar, apron, head, aged, lids, kind }); this.kind = k; }
  wearing(n, on) { if (!this.mesh[n]) return; this.mesh[n].visible = on; const x = this.mesh[n].userData.ink; if (x) x.visible = on; }
  // 話の途中で身ぶりを替える。前の姿からなめらかに移る
  gesture(k) { if (this.kind === k) return; this.was = this.now?.slice(); this.held = this.palms; this.mix = this.was ? 0 : 1; this.kind = this.form = k; this.dy = 0; this.t = 0; }
  // kind は体のどちら側か、form は打ち方の表（pose.js）、dy はふだんより高い・低い球
  swing(kind, before, form = kind, dy = 0) { this.kind = kind; this.form = form; this.dy = dy; this.t = -before; }
  split() { if (this.t > .6 || this.t < -.9) this.hop = 0; }
  // 面の中心
  head() { return this.racket.localToWorld(V(0, .44, 0)); }
  place(n) { this.P[n].copy(this.off[n]).applyQuaternion(this.W[this.up[n]]).add(this.P[this.up[n]]); }
  fk(n, q) { this.place(n); if (q) this.W[n].copy(q); }

  update(dt) {
    const { W, P, off, rest, kind, G } = this; this.t += dt; this.idle += dt; this.hop += dt;
    const form = this.form, K = STROKE[form], [on, offAt] = PLANT[form], t = this.t, v = this.speed, run = smooth(v, .15, 1.3), sp = smooth(v, 3.8, 6), snap = dt < .001;
    // 1. 足の運び
    this.ph += dt * (clamp(v / 3.1, .8, 1.6) / CLIP.Jog_Fwd_Loop.time * (1 - sp) + clamp(v / 5.6, .85, 1.35) / CLIP.Sprint_Loop.time * sp);
    gaitAt('Jog_Fwd_Loop', this.ph, G, 1); if (sp > 0) gaitAt('Sprint_Loop', this.ph, G, sp);
    // 2. 打つ姿勢。待っているあいだは小刻みに弾む
    const a = sample(form, t); if (this.mix < 1) { this.mix = Math.min(1, this.mix + dt / .55); const u = smooth(this.mix); a.forEach((x, i) => { a[i] = this.was[i] + (x - this.was[i]) * u; }); } this.now = a.slice();
    const low = Math.max(0, -this.dy), high = Math.max(0, this.dy), near = smooth(t, -.34, -.05) * (1 - smooth(t, .1, .36)), wide = smooth(t, -.6, -.12) * (1 - smooth(t, .16, .6));
    // 球の高さに合わせる。低ければひざを折って前にかがみ、高ければ伸び上がる
    a[1] += (low * .42 - high * .2) * wide; a[5] += low * .55 * wide; a[8] += this.dy * near; a[11] += this.dy * (kind === 'back' && form === 'back' ? 1 : .4) * near; a[14] += this.dy * .4 * near;
    const g = i => V(a[i], a[i + 1], a[i + 2]), wu = smooth(t, K[0][0], K[0][0] + .3) * (1 - smooth(t, K.at(-1)[0] - .35, K.at(-1)[0]));
    const plant = smooth(t, on - .16, on) * (1 - smooth(t, offAt, offAt + .22)), wantL = Math.max(plant, 1 - run), wantU = Math.max(wu, 1 - run, .4);
    this.wl += (wantL - this.wl) * (snap ? 1 : clamp(dt * 16)); this.w += (wantU - this.w) * (snap ? 1 : clamp(dt * 14));
    const wl = this.wl, w = this.w, still = (1 - wu) * (1 - run), beat = this.idle * 7.4, h0 = this.hop;
    const jump = h0 < .42 ? Math.sin(h0 / .42 * Math.PI) * .075 * (1 - wu) : 0, land = h0 > .42 && h0 < .75 ? Math.sin((h0 - .42) / .33 * Math.PI) * .06 * (1 - wu) : 0, bob = still * .018 * Math.sin(beat) + jump - land;
    const yaw = Q().setFromAxisAngle(UP, this.dir), breath = Math.sin(this.idle * 2.6) * .012, tw = a[3] + a[4];
    // 腰
    W[HIPS].copy(yaw).multiply(G.q[HIPS]).slerp(Q().setFromAxisAngle(V(1, 0, 0).applyAxisAngle(UP, a[3] * .5), a[5] * .4).multiply(about(0, 1, 0, a[3])), wl);
    const hp = P[HIPS].copy(G.hip).multiplyScalar(rest[HIPS].y).applyQuaternion(yaw).add(rest[HIPS]).lerp(rest[HIPS].clone().add(V(a[0] + still * .012 * Math.sin(beat / 2), -a[1] + bob, a[2])), wl);
    // 背中。腰の向きに胸のひねりを足す
    const bend = V(1, 0, 0).applyAxisAngle(UP, tw * .5);
    SPINE.forEach((n, i) => {
      const u = (i + 1) / 3, q = Q().setFromAxisAngle(bend, a[5] * (.4 + .6 * u) + breath * u).multiply(about(0, 0, 1, a[6] * u)).multiply(about(0, 1, 0, a[3] + a[4] * u));
      this.fk(n, Q().setFromAxisAngle(UP, this.dir * (1 - .75 * u)).multiply(G.q[n]).slerp(q, w));
    });
    const chest = W[SPINE[2]];
    // 首と頭。球を目で追う
    let ty = this.gaze, tp = .04; if (this.eyes) { const e = this.root.worldToLocal(this.eyes.clone()).sub(V(hp.x, 1.5 * this.size, hp.z)); ty = Math.atan2(e.x, e.z); tp = clamp(-Math.atan2(e.y, Math.hypot(e.x, e.z)), -.75, .5); if (Math.abs(ty) > 2) ty = 0; ty = clamp(ty, -1.15, 1.15); }
    if (kind === 'slump') { tp = .95; ty = 0; } if (kind === 'pStrings' && t < 1.9) { tp = .32; ty = -.5; } if (kind === 'pSky') { tp = t < .4 ? .1 : t < 1.6 ? -.6 : .1; ty = 0; } if (kind === 'strum') { tp = .42; ty = .35; } if (kind === 'read' || kind === 'mend' || kind === 'floor') { tp = .42; ty = 0; } if (kind === 'doze') { tp = .5; ty = .15; }
    const sp_ = this.voice = (this.voice ?? 0) + ((this.say > 0 ? 1 : 0) - (this.voice ?? 0)) * clamp(dt * 8), nod = this.idle; tp += sp_ * (.045 * Math.sin(nod * 4.3) + .03 * Math.sin(nod * 7.1)); ty += sp_ * .04 * Math.sin(nod * 2.3);
    const kk = snap ? 1 : clamp(dt * 13); this.yaw += (ty - this.yaw) * kk; this.pitch += (tp - this.pitch) * kk;
    const lookQ = about(0, 1, 0, this.yaw).multiply(about(1, 0, 0, this.pitch)).multiply(about(0, 0, 1, this.lean_ = (this.lean_ ?? 0) + ((this.tilt ?? 0) - (this.lean_ ?? 0)) * clamp(dt * 5))); this.fk(NECK, chest.clone().slerp(lookQ, .45)); this.fk(HEAD, lookQ);
    // 腕
    // 手の形も、身ぶりの切り替えに合わせて混ぜる。[曲げ, ひねり, ひじ x y z]
    const free = !this.racket.visible, u_ = smooth(this.mix), hand = s => this.phone && s === 'L' ? [.7, .2, 1, -.5, .5] : this.palms?.[s], shape = s => { const [c, w_ = 0, e = [s === 'R' ? -.75 : .75, -.75, -.35]] = HAND[form][s], to = [c, w_, ...e], from = this.held?.[s]; return from && u_ < 1 ? to.map((x, i) => from[i] + (x - from[i]) * u_) : to; };
    this.palms = HAND[form] ? { R: shape('R'), L: shape('L') } : null;
    const y = g(13).normalize(), f = g(16), z = f.addScaledVector(y, -f.dot(y)).normalize(), both = form === 'back' && t > -.75 && t < .7 || form === 'one' && t > -.75 && t < -.16, turned = Q().setFromAxisAngle(UP, this.dir * .3);
    for (const [s, k, o] of [['R', -1, 7], ['L', 1, 10]]) {
      const sh = S(s + '_Shoulder'), ua = S(s + '_UpperArm'), la = S(s + '_LowerArm'), ha = S(s + '_Hand'), call = this.phone && s === 'L', goal = call ? V(.135, -.035, .035).applyQuaternion(W[HEAD]).add(P[HEAD]) : g(o).multiplyScalar(this.size), gq = n => turned.clone().multiply(G.q[n]);
      if (!call) goal.y += bob * .8;
      // 腕を上げると肩も上がる
      const lift = clamp((goal.y / this.size - 1.35) / .5) * .5, fwd = clamp(goal.z / .5, -.5, 1) * .22; this.fk(sh, gq(sh).slerp(chest.clone().multiply(about(0, 0, 1, k * lift)).multiply(about(0, 1, 0, -k * fwd)), w)); this.place(ua);
      const r = reach(P[ua], off[la].length(), off[ha].length(), goal, (hand(s) ? V(...hand(s).slice(2)) : V(k * .75, -.75, -.35)).applyAxisAngle(UP, tw * .7)), hinge = r.side.clone().negate(), base = frame(V(k, 0, 0), V(0, 0, 1)).invert();
      const qu = frame(r.d1, hinge).multiply(base), ql = frame(r.d2, hinge).multiply(base);
      // 手。右は柄を握り、左は両手打ちのときだけ添える
      let qh;
      if (s === 'R' && !free || both) { const X = r.d2.clone().addScaledVector(y, -r.d2.dot(y)); if (X.length() < .3) X.addScaledVector(z, .5); X.normalize().multiplyScalar(k); qh = ql.clone().slerp(Q().setFromRotationMatrix(_m.makeBasis(X, y.clone().cross(X), y)), .82); }
      else qh = ql.clone().multiply(about(1, 0, 0, kind === 'fist' ? -1.2 : -.3 - (hand(s)?.[1] ?? 0)));
      ql.slerp(Q().setFromUnitVectors(V(k, 0, 0).applyQuaternion(qh), r.d2).multiply(qh), .55);
      this.fk(ua, gq(ua).slerp(qu, w)); this.fk(la, gq(la).slerp(ql, w)); this.fk(ha, gq(ha).slerp(qh, w));
    }
    // 脚。着いた足は地面から動かさない
    this.root.rotation.set(0, this.face, 0); this.root.updateMatrixWorld(true);
    for (const [s, k, o] of [['L', 1, 19], ['R', -1, 23]]) {
      const ul = S(s + '_UpperLeg'), ll = S(s + '_LowerLeg'), ft = S(s + '_Foot'), toe = S(s + '_ToeBase'), fy = a[o + 3], gq = n => yaw.clone().multiply(G.q[n]); let x = a[o], h = a[o + 1], zz = a[o + 2];
      h += still * Math.max(0, Math.sin(beat / 2 + (k > 0 ? 0 : Math.PI))) * .03 + jump * .8;
      const spot = this.root.localToWorld(V(x, 0, zz)), hold = this.feet[s];
      if (wl > .6 && h < .02 && plant > .5) { if (hold && hold.distanceTo(spot) < .4) { hold.lerp(spot, clamp(dt * 1.5)); const l = this.root.worldToLocal(hold.clone()); x = l.x; zz = l.z; } else this.feet[s] = spot; } else this.feet[s] = null;
      const heel = clamp(h * 4.2, 0, .95), qy = about(0, 1, 0, fy), qf = qy.clone().multiply(about(1, 0, 0, heel)), goal = V(0, rest[ft].y + h, .08 * Math.sin(heel)).applyQuaternion(qy).add(V(x, 0, zz));
      this.place(ul); const r = reach(P[ul], off[ll].length(), off[ft].length(), goal, V(k * .12 + Math.sin(fy) * .8, 0, Math.cos(fy) * .8 + .2));
      const leg = (d, n) => frame(d, r.side).multiply(frame(off[n], V(0, 0, 1)).invert());
      this.fk(ul, gq(ul).slerp(leg(r.d1, ll), wl)); this.fk(ll, gq(ll).slerp(leg(r.d2, ft), wl)); this.fk(ft, gq(ft).slerp(qf, wl)); this.fk(toe, gq(toe).slerp(h < .16 ? qy : qf, wl));
    }
    // 指
    for (const [s, k] of [['R', -1], ['L', 1]]) {
      const c = hand(s) ? hand(s)[0] : s === 'R' && !free || both ? 1.15 : kind === 'fist' && t > -.2 ? 1.5 : .4, hq = W[S(s + '_Hand')];
      for (const n of ['Index', 'Middle', 'Ring', 'Little']) for (let i = 1; i < 4; i++) W[S(`${s}_${n}${i}`)].copy(hq).multiply(about(0, 0, 1, -k * c * i * .92));
      for (let i = 1; i < 4; i++) W[S(`${s}_Thumb${i}`)].copy(hq).multiply(about(0, 1, 0, k * (c > 1 ? .25 + .3 * i : .1))).multiply(about(0, 0, 1, -k * (c > 1 ? .7 : kind === 'tHips' ? 1.1 : .2)));
    }
    for (const s of ['L', 'R']) W[`J_Adj_${s}_FaceEye`].copy(W[HEAD]).multiply(about(0, 1, 0, clamp(ty - this.yaw, -.2, .2)));
    // 3. 骨へ書く
    for (const b of this.list) { const p = this.up[b.name]; b.quaternion.copy(p ? W[p].clone().invert().multiply(W[b.name]) : W[b.name]); } this.B[HIPS].position.copy(hp);
    // 4. ラケット。握った手の中に置く
    const hq = W[S('R_Hand')], rq = Q().setFromRotationMatrix(_m.makeBasis(y.clone().cross(z), y, z)), carry = hq.clone().multiply(about(1, 0, 0, Math.PI / 2 - .25));
    this.racket.position.set(-.068, -.022, .012).applyQuaternion(hq).add(P[S('R_Hand')]); this.racket.quaternion.copy(carry.slerp(rq, smooth(w, .45, 1)));
    if (this.handset) this.handset.visible = !!this.phone; this.root.updateMatrixWorld(true);
    this.trail('hair', V(0, .1, 0).applyQuaternion(W[HEAD]).add(P[HEAD]), W[HEAD], 420, 15, .055, this.hairSway, dt); this.trail('cloth', P[SPINE[1]], W[SPINE[0]], 300, 13, .06, this.clothSway, dt);
    this.drops.forEach((m, i) => { const u = (this.idle * .35 + i * .37) % 1, path = m.userData.path, k = u * u * (path.length - 1.001), j = Math.floor(k); m.visible = !!this.wet && path.length > 1; if (m.visible) m.position.copy(path[j]).lerp(path[j + 1], k - j); m.scale.setScalar(Math.min(1, u * 6, (1 - u) * 8)); });
    this.emote(dt);
  }
  // 髪と服の遅れ。ばねで付いてくる点との差を、揺れの向きにする
  trail(key, local, q, k, c, max, out, dt) {
    const s = this.lag[key], at = this.root.localToWorld(local.clone());
    if (!s.p || dt <= 0 || s.p.distanceTo(at) > .6) { s.p = at; s.v.set(0, 0, 0); out.value.set(0, 0, 0); return; }
    for (let i = 0, h = dt / 3; i < 3; i++) { s.v.addScaledVector(at.clone().sub(s.p), k * h).multiplyScalar(Math.exp(-c * h)); s.p.addScaledVector(s.v, h); }
    const d = s.p.clone().sub(at).clampLength(0, max); d.x += .004 * Math.sin(this.idle * 3.1); out.value.copy(d.applyQuaternion(this.root.quaternion.clone().multiply(q).invert()));
  }
  // 表情はなめらかに移る。打つ瞬間は歯を食いしばり、ときどき瞬きする
  emote(dt) {
    this.blinkAt -= dt; const b = this.blinkAt < .12 ? 1 - Math.abs(this.blinkAt - .06) / .06 : 0; if (this.blinkAt < 0) this.blinkAt = 1.5 + Math.random() * 3;
    const mood = this.mood === 'focus' ? this.look.calm : this.mood, m = this.mood === 'focus' && this.t > -.32 && this.t < .22 && this.kind !== 'fist' ? 'grit' : mood;
    // 話すあいだ、口を音節の速さで開け閉めする。もう開いている顔では小さく
    this.say = Math.max(0, this.say - dt); const beat = this.idle * 11, open = this.say > 0 ? clamp(.45 + .55 * Math.sin(beat) + .35 * Math.sin(beat * .43 + 1)) * (m === 'joy' || m === 'shout' ? .25 : .75) : 0;
    FACES.forEach((n, i) => {
      if (n === 'talk') { this.feel.talk += (open - this.feel.talk) * clamp(dt * 26); for (const x of ['face', ...EYES]) this.mesh[x].morphTargetInfluences[i] = this.feel.talk; return; }
      const want = n === 'blink' ? (this.kind === 'doze' ? 1 : m === 'joy' || m === 'regret' ? 0 : Math.max(this.look.lids, clamp(b))) : m === 'smile' ? (n === 'joy' ? .3 : 0) : n === 'grin' ? (m !== 'warm' ? 0 : this.say > 0 ? .25 : 1) : n === m ? 1 : n === 'worry' && m === 'warm' ? this.look.kind : 0; this.feel[n] = n === 'blink' ? want : this.feel[n] + (want - this.feel[n]) * (dt < .001 ? 1 : clamp(dt * 15));
      for (const x of ['face', ...EYES]) this.mesh[x].morphTargetInfluences[i] = this.feel[n];
    });
  }
}
