// 選手1人。体・顔・髪は VRoid の公式モデル（CC0）から rider.py で作った。こぐ姿勢は毎回計算する。
// 骨は素の姿勢で回転なしなので、向きは全部「根元から見た向き」で計算し、最後に親からの向きへ直す。
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { clone as cloneSkinned } from 'three/addons/utils/SkeletonUtils.js';
import glb from './rider.glb';
import { V, cel, ink, canvas, clamp, ease, mix, rnd } from './look.js';
import { trimHair, moreHair, easeBrow, FACE, SCALP, scalp, marks } from './traits.js';
import { Bike, FarBike, helmet, curve, pedalAt, HOOD, SADDLE } from './bike.js';

const Q = () => new THREE.Quaternion(), _m = new THREE.Matrix4(), X = V(1, 0, 0), Y = V(0, 1, 0), Z = V(0, 0, 1);
const about = (ax, a) => Q().setFromAxisAngle(ax, a);
const basis = (d, side) => { const x = d.clone().normalize(), z = x.clone().cross(side).normalize(); return Q().setFromRotationMatrix(_m.makeBasis(x, z.clone().cross(x), z)); };
const turn = (d, side, d0, side0) => basis(d, side).multiply(basis(d0, side0).invert());

let kit; export async function loadKit() { kit = await new GLTFLoader().parseAsync(glb.slice().buffer, ''); }
const B = n => 'J_Bip_' + n, HIPS = B('C_Hips'), SPINE = [B('C_Spine'), B('C_Chest'), B('C_UpperChest')], NECK = B('C_Neck'); export const HEAD = B('C_Head');
const LIDS = ['white', 'iris', 'shine', 'line', 'lash']; // 笑っても目は大きく開けておく（細めるとにらんで見える）
export const FACES = ['calm', 'focus', 'grit', 'gasp', 'shout', 'smirk', 'joy', 'sad', 'blink'];
const EYES = ['white', 'iris', 'shine', 'mouth', 'line', 'lash', 'brow'];

// A から goal へ、bend の側へ曲げて届かせる
function reach(A, l1, l2, goal, bend) {
  const dir = goal.clone().sub(A), d = clamp(dir.length(), Math.abs(l1 - l2) + .02, (l1 + l2) * .999); dir.normalize();
  const k = Math.acos(clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)), side = bend.clone().addScaledVector(dir, -bend.dot(dir)).normalize();
  const mid = A.clone().addScaledVector(dir, Math.cos(k) * l1).addScaledVector(side, Math.sin(k) * l1), end = A.clone().addScaledVector(dir, d);
  return { d1: mid.clone().sub(A).normalize(), d2: end.sub(mid).normalize(), side };
}

// 布と肌の塗り分け。vR は素の姿勢（腕を横に広げて立つ）での位置。寸法は rider.py と同じ
const SUIT = /* glsl */`
  float ax = abs(vR.x), y = vR.y, arm = step(.2, ax);
  bool jersey = y > .935 && (y < 1.456 || y < 1.53 && ax > .058) && ax < .285, shorts = y <= .935 && y > .665 && ax < .25, sock = y < .272, glove = ax > .585 && ax < .70;
  if (jersey) {
    col = uMain; float back = step(vR.z, -.004);
    if (uKind > 1.5) { col = mix(col, uSub, step(1.20, y) * step(y, 1.27) * (1. - arm)); }  // 観客のTシャツ
    else if (uKind < .5) { // 緑：胸の白い線と、中央の縦線
      col = mix(col, uSub, step(1.235, y) * step(y, 1.262) * (1. - arm)); col = mix(col, uSub, step(ax, .010) * (1. - back)); col = mix(col, uDark, step(y, 1.00) * (1. - arm));
      col = mix(col, uSub, step(.262, ax));
    } else { // 紫：肩から脇へ斜めの橙
      float d = y + ax * .9 * (1. - arm); col = mix(col, uDark, step(y, 1.16) * (1. - arm)); col = mix(col, uSub, step(1.295, d) * step(d, 1.335) * (1. - arm)); col = mix(col, uSub, step(1.16, y) * step(y, 1.175) * (1. - arm)); col = mix(col, uSub, step(.235, ax) * step(ax, .262));
    }
    col = mix(col, col * .72, step(ax, .0022) * (1. - back));
    vec2 q = vec2(.5 - vR.x / .19 * 1., (y - 1.02) / .17); if (uKind < 1.5 && back > .5 && q.x > 0. && q.x < 1. && q.y > 0. && q.y < 1.) { vec4 n = texture2D(uNum, vec2(q.x, q.y)); col = mix(col, n.rgb, n.a); }
    col = mix(col, col * .7, back * step(abs(y - 1.185), .002) * step(ax, .11)); col = mix(col, col * .7, step(abs(ax - .1335), .0011) * step(1.3, y));
    gBump = (vnoise(vec2(vR.x * 16. + y * 11., y * 30.)) - .5) * .34 * (1. - arm * .4);
  } else if (uKind > 1.5 && y <= .935 && ax < .25) { col = uDark; gBump = (vnoise(vec2(vR.x * 20., y * 20.)) - .5) * .3; }
  else if (shorts) { col = mix(uDark * .55, uSub, step(.118, ax - (y - .665) * .10) * step(-.03, vR.z) * step(vR.z, .035)); col = mix(col, uMain, step(y, .692)); gBump = (vnoise(vec2(vR.x * 20., y * 26.)) - .5) * .16; }
  else if (sock) { col = mix(vec3(.96), uMain, step(.240, y)); }
  else if (glove && uKind < 1.5) { col = mix(uDark, uSub, step(.665, ax)); }
  else { col *= uSkin; }
`;
const numbers = {}, plate = n => numbers[n] ??= canvas(256, 220, (g, w, h) => { g.fillStyle = '#fff'; g.beginPath(); g.roundRect(6, 6, w - 12, h - 12, 22); g.fill(); g.fillStyle = '#15171c'; g.font = '900 178px "Arial Black", Impact, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(n, w / 2, h / 2 + 12, w - 40); });
const BASE = { skin: 0xffffff, hair: 0x54332a, style: 'hairShort', eye: 0xb0562a, kind: 0, main: 0x178a76, sub: 0xffffff, dark: 0x0d3c37, shoe: 0xffffff, frame: 0xffffff, accent: 0x178a76, cap: 0xffffff, capLine: 0x178a76, num: '12', build: 0, tall: 1, brow: 0x2a1a18, flip: false, base: {}, shape: {}, glasses: 0, band: 0 };
const flipped = {}; // 髪を左右に返した形
const mirror = (n, g) => { if (!flipped[n]) { const c = flipped[n] = g.clone(); for (const k of ['position', 'normal']) { const a = c.attributes[k]; for (let i = 0; i < a.count; i++) a.setX(i, -a.getX(i)); } const x = c.index.array; for (let i = 0; i < x.length; i += 3) { const t = x[i]; x[i] = x[i + 1]; x[i + 1] = t; } } return flipped[n]; };

/* 顔つき。eye=目の縦 [倍率, つり上がり] brow=眉 [太さ, 下げ(m), 角度] jaw=あごの幅 long=あごの長さ fringe=前髪と [前, 横と後ろ] の長さ。loud=小さく出す絵のために目・眉・口を大きくする倍率。目のまわりは顔の皮も一緒に動かす */
function shaped(mesh, { eye = [1, 0], brow = [1, 0, 0], jaw = 0, long = 0, loud = 1, lips = 1 }) {
  const mid = n => { const a = mesh[n].geometry.attributes.position, m = [0, 0]; for (let i = 0; i < a.count; i++) { m[0] += Math.abs(a.getX(i)) / a.count; m[1] += a.getY(i) / a.count; } return m; }, [ex, ey] = mid('iris'), [bx, by] = mid('brow'), my = mid('mouth')[1], near = (u, v, r) => Math.exp(-((u / r) ** 4) - ((v / r) ** 4));
  for (const n of ['face', ...EYES]) { if (!mesh[n]) continue; const g = mesh[n].geometry = mesh[n].geometry.clone(), a = g.attributes.position;
    for (let i = 0; i < a.count; i++) { let x = a.getX(i), y = a.getY(i); if (loud > 1) { const s = Math.sign(x) || 1, k = loud - 1, e = n === 'brow' || n === 'mouth' ? 0 : k * near(Math.abs(x) - ex, y - ey, .032), m = n === 'brow' ? 0 : lips * k * 1.3 * near(x, y - my, .034); x += s * (Math.abs(x) - ex) * e + x * m; y += (y - ey) * e + (y - my) * m; if (n === 'brow') y = by + (y - by) * (1 + k * 4 / brow[0] ** 2); } const u = Math.abs(x) - ex, v = y - ey, w = n === 'brow' ? 0 : Math.exp(-((u / .024) ** 4) - (v / .022) ** 4), d = clamp((ey - .012 - y) / .055), out = Math.abs(x) - bx;
      if (n === 'brow') y = by - brow[1] + (y - by) * brow[0] + out * brow[2]; else y += v * (eye[0] - 1) * w + u * eye[1] * w; x *= 1 + jaw * d; y -= long * d * d; a.setXY(i, x, y); }
    a.needsUpdate = true; }
}
/* 髪の長さ。ヘルメットのふち（頭の骨から .125 上）を基準に縮める・伸ばす */
function cutHair(mesh, n, head, [front, back]) { const g = mesh[n].geometry = mesh[n].geometry.clone(), a = g.attributes.position, top = head.y + .125; for (let i = 0; i < a.count; i++) { const y = a.getY(i), f = clamp((a.getZ(i) - head.z - .01) / .05); if (y < top) a.setY(i, top + (y - top) * mix(back, front, f)); } a.needsUpdate = true; }

export class Rider {
  constructor(look = {}, far = false) {
    const L = this.look = { ...BASE, ...look }, root = this.root = new THREE.Group(), s = cloneSkinned(kit.scene); this.far = far;
    this.bike = far ? new FarBike({ frame: L.frame, accent: L.accent }) : new Bike({ frame: L.frame, accent: L.accent }); root.scale.setScalar(L.tall); this.man = new THREE.Group(); this.man.add(s); root.add(this.bike.root, this.man);
    this.B = {}; const mesh = this.mesh = {}; s.traverse(o => { if (o.isBone) this.B[o.name] = o; else if (o.isSkinnedMesh) mesh[o.name] = o; });
    this.list = []; this.B[HIPS].traverse(b => { if (b.isBone) this.list.push(b); }); this.off = {}; this.up = {}; this.rest = {}; this.W = {}; this.P = {};
    for (const b of this.list) { const n = b.name, p = b === this.B[HIPS] ? null : b.parent.name; this.up[n] = p; this.off[n] = b.position.clone(); this.rest[n] = b.position.clone().add(p ? this.rest[p] : V()); this.W[n] = Q(); this.P[n] = V(); }
    for (const [n, o] of Object.entries(mesh)) { const drop = n.startsWith('hair') ? (far ? n !== 'hairFar' : n !== L.style && n !== 'hairBack') : far ? n === 'suit' || n === 'mouth' || n === 'shine' || n === 'lash' || n === 'collar' : n === 'suitFar'; if (drop || n === 'hairBack' && (L.chibi?.back === 'tail' || L.chibi?.style === 'buzz')) { o.removeFromParent(); delete mesh[n]; } }
    if (!far) shaped(mesh, L.shape);
    if (L.flip && !far && mesh[L.style]) mesh[L.style].geometry = mirror(L.style, mesh[L.style].geometry); if (!far && L.chibi) { trimHair(mesh, L.style, this.rest[HEAD], L.chibi); if (mesh.hairBack) trimHair(mesh, 'hairBack', this.rest[HEAD], L.chibi); easeBrow(mesh, L.shape.brow[2], FACES); mesh.face.geometry.setAttribute('_rest', mesh.face.geometry.attributes.position.clone()); } else if (!far && L.shape.fringe && mesh[L.style]) cutHair(mesh, L.style, this.rest[HEAD], L.shape.fringe); if (far) { mesh.suit = mesh.suitFar; delete mesh.suitFar; }
    const tex = n => mesh[n] ? pick(n) : null, pick = n => { const t = mesh[n].material.map; if (t.colorSpace) { t.colorSpace = THREE.NoColorSpace; t.needsUpdate = true; } t.anisotropy = 4; return t; }, C = c => ({ value: new THREE.Color(c) }), M = {};
    const hs = this.sway = { value: V() }, skin = [1.12, .92, .90], hair = { side: THREE.DoubleSide, sway: hs, shade: [.72, .72, .9], bias: .1, rim: L.chibi ? .35 : .9, open: .12 };
    const tone = new THREE.Color(L.hair).multiplyScalar(L.chibi && !far ? 1.3 : 1), cp = L.chibi && !far;
    M.face = cel(L.skin, { map: tex('face'), shade: skin, bias: -.42, soft: .04, rim: .3, open: .15, ...(cp ? { paint: FACE, key: 'face', uni: { ...marks(L.chibi), ...scalp(L.chibi, tone) } } : {}) });
    M.suit = cel(far ? 0xf6d2b8 : 0xffffff, { map: far ? null : tex('suit'), shade: skin, rim: .55, open: .08, paint: cp ? SUIT + SCALP : SUIT, key: cp ? 'suitH' : 'suit', uni: { ...(cp ? scalp(L.chibi, tone) : {}), uMain: C(L.main), uSub: C(L.sub), uDark: C(L.dark), uSkin: C(L.skin), uNum: { value: plate(L.num) }, uKind: { value: L.kind }, uBuild: { value: L.build } } });
    M.collar = cel(L.dark, { side: THREE.DoubleSide, rim: .6, key: 'collar', uni: { uSub: C(L.sub) }, paint: 'col = mix(col, uSub, step(1.464 + vR.z * -.24, vR.y));' });
    M.shoe = cel(L.shoe, { gloss: .10, rim: .5, key: 'shoe', paint: 'float y = vR.y; col = mix(col, uAcc, step(y, .020)); col = mix(col, uAcc, step(vR.z, -.055));', uni: { uAcc: C(L.accent) } });
    M.hairFar = M.hairShort = M.hairSpiky = cel(tone, { ...hair, map: tex(far ? 'hairFar' : L.style) }); M.hairBack = cel(tone, { ...hair, map: tex('hairBack'), alphaTest: .5 });
    EYES.forEach((n, i) => { if (!mesh[n]) return; M[n] = new THREE.MeshBasicMaterial({ map: tex(n), color: n === 'iris' ? new THREE.Color(L.eye).multiplyScalar(L.chibi ? 1.75 : 1) : n === 'brow' ? L.brow : n === 'line' || n === 'lash' ? 0x2c1a1c : 0xffffff, transparent: true, depthWrite: n === 'white' || n === 'mouth', alphaTest: n === 'mouth' ? .5 : .02 }); mesh[n].renderOrder = 2 + i; });
    for (const [n, o] of Object.entries(mesh)) {
      const eye = EYES.includes(n), hairy = n.startsWith('hair'); o.material = M[n]; o.frustumCulled = false; o.castShadow = !eye && n !== 'face'; o.receiveShadow = !eye && !hairy && n !== 'face';
      if (eye || far || !o.visible || n === 'hairBack') continue;
      const x = new THREE.SkinnedMesh(o.geometry, ink(n === 'face' ? .7 : hairy ? .6 : .9, { sway: hairy ? hs : null, build: n === 'suit' ? M.suit.userData.uBuild : null })); x.morphTargetInfluences = o.morphTargetInfluences; x.morphTargetDictionary = o.morphTargetDictionary; x.frustumCulled = false; x.bind(o.skeleton, o.bindMatrix); o.parent.add(x);
    }
    if (L.chibi && !far) this.B[HEAD].scale.setScalar(1.07); this.B[HEAD].add(this.cap = helmet({ color: L.cap, accent: L.capLine, far }));
    if (!far && L.chibi) { const g = moreHair(L.chibi); if (g) this.B[HEAD].add(new THREE.Mesh(g, cel(L.hair, { shade: [.72, .72, .9], bias: .12, rim: .35, open: .12, key: 'more' })), new THREE.Mesh(g, ink(.7))); }
    if (!far && L.glasses) { // めがね。レンズの縁2つと、つなぎと、つる
      const m = cel(L.glasses, { gloss: .6, rim: .4 }), h = this.B[HEAD], add = p => h.add(new THREE.Mesh(curve(p, .0026, 40, 5), m)), a = mesh.iris.geometry.attributes.position; let y = 0, z = -9; for (let i = 0; i < a.count; i++) { y += a.getY(i) / a.count; z = Math.max(z, a.getZ(i)); } y -= this.rest[HEAD].y; z += .020 - this.rest[HEAD].z;
      for (const k of [1, -1]) { const q = []; for (let i = 0; i <= 28; i++) { const a = i / 28 * Math.PI * 2, c = Math.cos(a), s = Math.sin(a), e = L.roundG ? 2 : 5, r = (L.roundG ? 1.04 : 1) / (Math.abs(c) ** e + Math.abs(s) ** e) ** (1 / e), tall_ = L.roundG ? 1.38 : 1; const n = L.chibi ? 1.18 : 1, x = .034 + (L.chibi ? .002 : 0) + .023 * c * r * n; q.push(V(k * x, y + .0155 * s * r * n * tall_, z - x * x * 6)); } add(q); add([V(k * .057, y + .006, z - .020), V(k * .078, y + .008, .045), V(k * .080, y + .006, .0)]); }
      add([V(L.chibi ? -.007 : -.011, y + .004, z - .001), V(0, y + .007, z + .003), V(L.chibi ? .007 : .011, y + .004, z - .001)]); }
    if (!far && L.band) { const q = []; for (let i = 0; i <= 40; i++) { const a = i / 40 * Math.PI * 2; q.push(V(Math.sin(a) * .094, .100 + Math.cos(a) * .012, .004 + Math.cos(a) * .112)); } for (const d of [-.007, 0, .007]) this.B[HEAD].add(new THREE.Mesh(curve(q.map(p => p.clone().add(V(0, d, 0))), .0055, 48, 6), cel(L.band, { rim: .3 }))); }
    // 汗。ひたいとほおの粒
    this.drops = far ? [] : [[.050, .100, .088, .0036], [-.034, .108, .100, .0030], [.066, .040, .070, .0034], [-.070, .055, .062, .0032], [.012, -.040, .096, .0028]].map(([x, y, z, r]) => { const d = new THREE.Mesh(new THREE.SphereGeometry(r, 10, 8).scale(1, 1.7, .7), cel(0xe6f6ff, { shade: [1.25, 1.35, 1.35], gloss: .8, rim: 1.2 })); d.userData.at = V(x, y, z); this.B[HEAD].add(d); return d; });
    Object.assign(this, { ph: rnd() * 6, roll: 0, speed: 6, cad: 1.35, stand: 0, tuck: 0, lean: 0, push: 0, win: 0, thr: 0, yaw: 0, pitch: 0, sweat: 0, t: rnd() * 9, blinkAt: 1, feel: Object.fromEntries(FACES.map(n => [n, 0])), mood: { calm: 1 } });
  }
  place(n) { this.P[n].copy(this.off[n]).applyQuaternion(this.W[this.up[n]]).add(this.P[this.up[n]]); }
  /* 服とヘルメットの色を替える（ほかの学校の人） */
  dye(color) { const c = new THREE.Color(color), dark = c.clone().multiplyScalar(.42), u = this.mesh.suit.material.userData, pale = c.r + c.g + c.b > 2.3; u.uMain.value.copy(c); u.uDark.value.copy(dark); u.uSub.value.set(pale ? 0x23262e : 0xffffff); this.cap.children[0].material.color.set(pale ? 0x23262e : 0xffffff); this.cap.children[0].material.userData.uAcc.value.copy(c); }
  fk(n, q) { this.place(n); this.W[n].copy(q); }

  // stand 0=座る 1=立ちこぎ  tuck 0〜1=伏せる  push 0〜1=力の入り方  yaw・pitch=顔の向き  mood={表情:強さ}
  update(dt) {
    const { W, P, off, rest, B: bones } = this, L = this.look; this.t += dt; this.ph += dt * this.cad * Math.PI * 2; this.roll += dt * this.speed;
    const ph = this.ph, win = ease(this.win), thr = this.thr, st = ease(this.stand) * (1 - win), pw = this.push * (1 - win), beat = Math.sin(ph); // 左足が前（踏み込み）で +1
    // 自転車の左右の振り。踏む側と逆へ倒す
    const tilt = -beat * (1 - win) * (.022 + .035 * pw * (1 - st) + (.17 + .07 * pw) * st) + this.lean; this.bike.root.rotation.z = tilt; this.bike.update(this.roll, ph, this.speed);
    const onBike = v => v.applyAxisAngle(Z, tilt);
    // 腰
    const tk = this.tuck, sit = onBike(SADDLE.clone().add(V(0, .098, .012 - .05 * tk))), up = V(-beat * -.030, 1.135 + .022 * Math.cos(ph * 2 + .6), .015), hip = sit.lerp(up, st); hip.z -= .26 * thr; hip.y -= .07 * thr; hip.x += beat * .010 * (1 - st);
    const curl = mix(mix(.66, .84, st) + pw * .05 + tk * .16, .16, win), bob = Math.sin(ph * 2) * .02 * (pw + .3), total = mix(mix(1.02, 1.10, st) + pw * .10 + bob + thr * .22 + tk * .34, .10, win);
    W[HIPS].copy(about(Y, beat * .05 * (1 + st))).multiply(about(Z, beat * (.035 + .05 * st))).multiply(about(X, curl)); P[HIPS].copy(hip);
    const bx = -beat * .05 * st - this.lean * .3;
    SPINE.forEach((n, i) => { const u = (i + 1) / 3; this.fk(n, about(Z, bx * u + this.lean * .4 * u).multiply(about(Y, -beat * .05 * u)).multiply(about(X, mix(curl, total, u)))); });
    const chest = W[SPINE[2]], look = about(Y, this.yaw).multiply(about(X, this.pitch + .06 + bob * .6 - win * .22)).multiply(about(Z, -beat * .045 * (st + pw * .5) + this.yaw * .10));
    this.fk(NECK, chest.clone().slerp(look, .52)); this.fk(HEAD, look);
    for (const [s, k] of [['L', 1], ['R', -1]]) {
      // 脚。足首はペダルの位置から決まる
      const ul = B(s + '_UpperLeg'), ll = B(s + '_LowerLeg'), ft = B(s + '_Foot'), toe = B(s + '_ToeBase'), a = ph + (k > 0 ? 0 : Math.PI);
      const heel = .30 + .20 * Math.sin(a - 2.2) + .10 * st, fq = about(Z, tilt * .8).multiply(about(Y, k * .06)).multiply(about(X, heel)), pd = onBike(pedalAt(ph, k).add(V(-k * .012, .010, 0)));
      const ankle = pd.add(rest[ft].clone().sub(V(rest[ft].x, .004, .088)).applyQuaternion(fq)); this.place(ul);
      const r = reach(P[ul], off[ll].length(), off[ft].length(), ankle, V(k * .10, .15, 1));
      this.fk(ul, turn(r.d1, r.side, off[ll], Z)); this.fk(ll, turn(r.d2, r.side, off[ft], Z)); this.fk(ft, fq); this.fk(toe, fq);
      // 腕。手はブラケットを握る
      const sh = B(s + '_Shoulder'), ua = B(s + '_UpperArm'), la = B(s + '_LowerArm'), ha = B(s + '_Hand');
      this.fk(sh, chest.clone().multiply(about(Y, -k * .34)).multiply(about(Z, k * .10))); this.place(ua);
      const hx = V(-k * .10, -.22, 1).normalize(), hy = V(k * .72, .68, .1), hz = V().crossVectors(hx.clone().multiplyScalar(k), hy).normalize(), xx = hx.clone().multiplyScalar(k), hq = about(Z, tilt).multiply(Q().setFromRotationMatrix(_m.makeBasis(xx, hz.clone().cross(xx), hz)));
      const grip = onBike(V(k * (HOOD.x + .022), HOOD.y + .004, HOOD.z + .035)), wrist = grip.sub(V(k * .088, -.026, .012).applyQuaternion(hq));
      if (win > 0) { wrist.lerp(V(k * (.50 + .02 * Math.sin(this.t * 5)), 1.98, .02), win); hq.slerp(about(Z, k * 1.25), win); }
      const e = reach(P[ua], off[la].length(), off[ha].length(), wrist, V(k * (.62 + .1 * st), mix(-.62, -.1, win), -.35)), rx = V(k, 0, 0), rz = V(0, 0, -1);
      const uq = turn(e.d1, e.side, rx, rz), lq = turn(e.d2, e.side, rx, rz); lq.slerp(Q().setFromUnitVectors(V(k, 0, 0).applyQuaternion(hq), e.d2).multiply(hq), .5);
      this.fk(ua, uq); this.fk(la, lq); this.fk(ha, hq);
      for (const f of ['Index', 'Middle', 'Ring', 'Little']) for (let j = 1; j < 4; j++) this.fk(B(`${s}_${f}${j}`), W[this.up[B(`${s}_${f}${j}`)]].clone().multiply(about(Z, -k * (1 - win * .85) * (f === 'Index' ? [.55, .55, .3] : [.95, 1.1, .7])[j - 1])));
      for (let j = 1; j < 4; j++) this.fk(B(`${s}_Thumb${j}`), W[this.up[B(`${s}_Thumb${j}`)]].clone().multiply(about(Y, k * [.25, .35, .3][j - 1])).multiply(about(Z, -k * .25)));
    }
    for (const b of this.list) { const n = b.name, p = this.up[n]; if (p) b.quaternion.copy(W[p]).invert().multiply(W[n]); else { b.quaternion.copy(W[n]); b.position.copy(P[n]); } }
    // 顔
    const t = this.t; if (t > this.blinkAt + .16) this.blinkAt = t + 1.4 + rnd() * 2.5; const bl = clamp(1 - Math.abs(t - this.blinkAt - .08) / .08), pant = .5 + .5 * Math.sin(t * 9);
    for (const n of FACES) this.feel[n] += ((this.mood[n] ?? 0) - this.feel[n]) * (dt < .001 ? 1 : clamp(dt * 11));
    FACES.forEach((n, i) => { const v = (L.base[n] ?? 0) + (n === 'blink' ? bl * (1 - this.feel.joy) : n === 'gasp' ? this.feel.gasp * (.72 + .28 * pant) : this.feel[n]); for (const m of ['face', ...EYES]) if (this.mesh[m]) this.mesh[m].morphTargetInfluences[i] = n === 'joy' && L.chibi && LIDS.includes(m) ? v * .35 : v; });
    // 風で後ろへ流れる髪
    const w = clamp(this.speed / 9); this.sway.value.set(.006 * Math.sin(t * 13) - this.yaw * .01, .004 * Math.sin(t * 17), -.020 * w + .007 * w * Math.sin(t * 21)).applyAxisAngle(Y, -this.yaw);
    this.drops.forEach((d, i) => { d.visible = this.sweat > .05; const u = (t * .33 + i * .37) % 1; d.position.copy(d.userData.at).add(V(0, -.018 * u, .002 * u)); d.scale.setScalar(Math.min(1, u * 6) * this.sweat); });
  }
  // 沿道の観客。立って手をふる・拍手する（world.js が絵に焼いて並べる）
  cheer(two, up) {
    const { W, P, off, rest, B: bones } = this; this.bike.root.visible = this.cap.visible = false; for (const b of this.list) { W[b.name].identity(); P[b.name].copy(rest[b.name]); }
    for (const [s, k] of [['L', 1], ['R', -1]]) { const ua = B(s + '_UpperArm'), la = B(s + '_LowerArm'), ha = B(s + '_Hand'), high = two || k > 0, goal = up ? (high ? V(k * .34, 1.93, .10) : V(k * .30, 1.0, .12)) : high ? V(k * .13, 1.45, .36) : V(k * .27, .98, .10);
      const e = reach(P[ua], off[la].length(), off[ha].length(), goal, V(k, -.5, -.2)), q = turn(e.d2, e.side, V(k, 0, 0), V(0, 0, -1)); W[ua].copy(turn(e.d1, e.side, V(k, 0, 0), V(0, 0, -1))); W[la].copy(q); W[ha].copy(q); this.list.forEach(b => { if (/_(Index|Middle|Ring|Little|Thumb)/.test(b.name) && b.name.startsWith(B(s))) W[b.name].copy(q); }); }
    for (const b of this.list) { const n = b.name, p = this.up[n]; if (p) b.quaternion.copy(W[p]).invert().multiply(W[n]); else { b.quaternion.identity(); b.position.copy(rest[n]); } }
    FACES.forEach((n, i) => { for (const m of ['face', ...EYES]) if (this.mesh[m]) this.mesh[m].morphTargetInfluences[i] = n === (up ? 'shout' : 'joy') ? .8 : 0; });
  }
  head(v = V()) { return this.B[HEAD].getWorldPosition(v); }
}
