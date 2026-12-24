// 選手1人。体・顔・髪は VRoid の公式モデル（CC0）から rider.py で作った。こぐ姿勢は毎回計算する。
// 骨は素の姿勢で回転なしなので、向きは全部「根元から見た向き」で計算し、最後に親からの向きへ直す。
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { clone as cloneSkinned } from 'three/addons/utils/SkeletonUtils.js';
import glb from './rider.glb';
import { V, cel, ink, canvas, clamp, ease, mix, rnd } from './look.js';
import { Bike, helmet, pedalAt, HOOD, SADDLE } from './bike.js';

const Q = () => new THREE.Quaternion(), _m = new THREE.Matrix4(), X = V(1, 0, 0), Y = V(0, 1, 0), Z = V(0, 0, 1);
const about = (ax, a) => Q().setFromAxisAngle(ax, a);
const basis = (d, side) => { const x = d.clone().normalize(), z = x.clone().cross(side).normalize(); return Q().setFromRotationMatrix(_m.makeBasis(x, z.clone().cross(x), z)); };
const turn = (d, side, d0, side0) => basis(d, side).multiply(basis(d0, side0).invert());

let kit; export async function loadKit() { kit = await new GLTFLoader().parseAsync(glb.slice().buffer, ''); }
const B = n => 'J_Bip_' + n, HIPS = B('C_Hips'), SPINE = [B('C_Spine'), B('C_Chest'), B('C_UpperChest')], NECK = B('C_Neck'), HEAD = B('C_Head');
export const FACES = ['calm', 'focus', 'grit', 'gasp', 'shout', 'smirk', 'joy', 'blink'];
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
  bool jersey = y > .935 && y < 1.456 && ax < .285, shorts = y <= .935 && y > .665 && ax < .25, sock = y < .272, glove = ax > .585 && ax < .70;
  if (jersey) {
    col = uMain; float back = step(vR.z, -.004);
    if (uKind < .5) { // 緑：胸の白い線と、中央の縦線
      col = mix(col, uSub, step(1.235, y) * step(y, 1.262) * (1. - arm)); col = mix(col, uSub, step(ax, .010) * (1. - back)); col = mix(col, uDark, step(y, 1.00) * (1. - arm));
      col = mix(col, uSub, step(.262, ax));
    } else { // 紫：肩から脇へ斜めの橙
      float d = y + ax * .9 * (1. - arm); col = mix(col, uDark, step(y, 1.16) * (1. - arm)); col = mix(col, uSub, step(1.295, d) * step(d, 1.335) * (1. - arm)); col = mix(col, uSub, step(1.16, y) * step(y, 1.175) * (1. - arm)); col = mix(col, uSub, step(.235, ax) * step(ax, .262));
    }
    col = mix(col, col * .72, step(ax, .0022) * (1. - back));
    vec2 q = vec2(.5 - vR.x / .19 * 1., (y - 1.02) / .17); if (back > .5 && q.x > 0. && q.x < 1. && q.y > 0. && q.y < 1.) { vec4 n = texture2D(uNum, vec2(q.x, q.y)); col = mix(col, n.rgb, n.a); }
    col = mix(col, col * .7, back * step(abs(y - 1.185), .002) * step(ax, .11)); col = mix(col, col * .7, step(abs(ax - .1335), .0011) * step(1.3, y));
    gBump = (vnoise(vec2(vR.x * 16. + y * 11., y * 30.)) - .5) * .34 * (1. - arm * .4);
  } else if (shorts) { col = mix(uDark * .55, uSub, step(.118, ax - (y - .665) * .10) * step(-.03, vR.z) * step(vR.z, .035)); col = mix(col, uMain, step(y, .692)); gBump = (vnoise(vec2(vR.x * 20., y * 26.)) - .5) * .16; }
  else if (sock) { col = mix(vec3(.96), uMain, step(.240, y)); }
  else if (glove) { col = mix(uDark, uSub, step(.665, ax)); }
  else { col *= uSkin; }
`;
const numbers = {}, plate = n => numbers[n] ??= canvas(256, 220, (g, w, h) => { g.fillStyle = '#fff'; g.beginPath(); g.roundRect(6, 6, w - 12, h - 12, 22); g.fill(); g.fillStyle = '#15171c'; g.font = '900 178px "Arial Black", Impact, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(n, w / 2, h / 2 + 12, w - 40); });
const BASE = { skin: 0xffffff, hair: 0x54332a, style: 'hairShort', eye: 0xb0562a, kind: 0, main: 0x178a76, sub: 0xffffff, dark: 0x0d3c37, shoe: 0xffffff, frame: 0xffffff, accent: 0x178a76, cap: 0xffffff, capLine: 0x178a76, num: '12', build: 1, tall: 1, brow: 0x2a1a18 };

export class Rider {
  constructor(look = {}, far = false) {
    const L = this.look = { ...BASE, ...look }, root = this.root = new THREE.Group(), s = cloneSkinned(kit.scene); this.far = far;
    this.bike = new Bike({ frame: L.frame, accent: L.accent, far }); this.man = new THREE.Group(); this.man.add(s); root.add(this.bike.root, this.man);
    this.B = {}; const mesh = this.mesh = {}; s.traverse(o => { if (o.isBone) this.B[o.name] = o; else if (o.isSkinnedMesh) mesh[o.name] = o; });
    this.list = []; this.B[HIPS].traverse(b => { if (b.isBone) this.list.push(b); }); this.off = {}; this.up = {}; this.rest = {}; this.W = {}; this.P = {};
    for (const b of this.list) { const n = b.name, p = b === this.B[HIPS] ? null : b.parent.name; this.up[n] = p; this.off[n] = b.position.clone(); this.rest[n] = b.position.clone().add(p ? this.rest[p] : V()); this.W[n] = Q(); this.P[n] = V(); }
    const tex = n => { const t = mesh[n].material.map; if (t.colorSpace) { t.colorSpace = THREE.NoColorSpace; t.needsUpdate = true; } t.anisotropy = 4; return t; }, C = c => ({ value: new THREE.Color(c) }), M = {};
    const hs = this.sway = { value: V() }, skin = [1.12, .92, .90], hair = { side: THREE.DoubleSide, sway: hs, shade: [.72, .72, .9], bias: .1, rim: .9, open: .12 };
    M.face = cel(L.skin, { map: tex('face'), shade: skin, bias: -.42, soft: .04, rim: .3, open: .15 });
    M.suit = cel(0xffffff, { map: tex('suit') ?? null, shade: skin, rim: .55, open: .08, paint: SUIT, key: 'suit', uni: { uMain: C(L.main), uSub: C(L.sub), uDark: C(L.dark), uSkin: C(L.skin), uNum: { value: plate(L.num) }, uKind: { value: L.kind } } });
    M.collar = cel(L.dark, { side: THREE.DoubleSide, rim: .6, key: 'collar', uni: { uSub: C(L.sub) }, paint: 'col = mix(col, uSub, step(1.464 + vR.z * -.24, vR.y));' });
    M.shoe = cel(L.shoe, { gloss: .10, rim: .5, key: 'shoe', paint: 'float y = vR.y; col = mix(col, uAcc, step(y, .020)); col = mix(col, uAcc, step(vR.z, -.055));', uni: { uAcc: C(L.accent) } });
    M.hairShort = M.hairSpiky = cel(L.hair, { ...hair, map: tex('hairShort') }); M.hairBack = cel(L.hair, { ...hair, map: tex('hairBack'), alphaTest: .5 });
    EYES.forEach((n, i) => { M[n] = new THREE.MeshBasicMaterial({ map: tex(n), color: n === 'iris' ? L.eye : n === 'brow' ? L.brow : n === 'line' || n === 'lash' ? 0x2c1a1c : 0xffffff, transparent: true, depthWrite: n === 'white' || n === 'mouth', alphaTest: n === 'mouth' ? .5 : .02 }); mesh[n].renderOrder = 2 + i; });
    for (const [n, o] of Object.entries(mesh)) {
      const eye = EYES.includes(n), hairy = n.startsWith('hair'); o.material = M[n]; o.frustumCulled = false; o.castShadow = !eye && n !== 'face'; o.receiveShadow = !eye && !hairy && n !== 'face';
      if (hairy) o.visible = n === L.style || n === 'hairBack'; if (far && eye && n !== 'brow') o.visible = n === 'white' || n === 'iris' || n === 'line';
      if (eye || far || !o.visible || n === 'hairBack') continue;
      const x = new THREE.SkinnedMesh(o.geometry, ink(n === 'face' ? .7 : hairy ? .6 : .9, { sway: hairy ? hs : null })); x.morphTargetInfluences = o.morphTargetInfluences; x.morphTargetDictionary = o.morphTargetDictionary; x.frustumCulled = false; x.bind(o.skeleton, o.bindMatrix); o.parent.add(x);
    }
    this.B[HEAD].add(this.cap = helmet({ color: L.cap, accent: L.capLine }));
    // 汗。ひたいとほおの粒
    this.drops = [[.050, .100, .088, .0036], [-.034, .108, .100, .0030], [.066, .040, .070, .0034], [-.070, .055, .062, .0032], [.012, -.040, .096, .0028]].map(([x, y, z, r]) => { const d = new THREE.Mesh(new THREE.SphereGeometry(r, 10, 8).scale(1, 1.7, .7), cel(0xe6f6ff, { shade: [1.25, 1.35, 1.35], gloss: .8, rim: 1.2 })); d.userData.at = V(x, y, z); this.B[HEAD].add(d); return d; });
    Object.assign(this, { ph: rnd() * 6, roll: 0, speed: 6, cad: 1.35, stand: 0, lean: 0, push: 0, yaw: 0, pitch: 0, sweat: 0, t: rnd() * 9, blinkAt: 1, feel: Object.fromEntries(FACES.map(n => [n, 0])), mood: { calm: 1 } });
  }
  place(n) { this.P[n].copy(this.off[n]).applyQuaternion(this.W[this.up[n]]).add(this.P[this.up[n]]); }
  fk(n, q) { this.place(n); this.W[n].copy(q); }

  // stand 0=座る 1=立ちこぎ  push 0〜1=力の入り方  yaw・pitch=顔の向き  mood={表情:強さ}
  update(dt) {
    const { W, P, off, rest, B: bones } = this, L = this.look; this.t += dt; this.ph += dt * this.cad * Math.PI * 2; this.roll += dt * this.speed;
    const ph = this.ph, st = ease(this.stand), pw = this.push, beat = Math.sin(ph); // 左足が前（踏み込み）で +1
    // 自転車の左右の振り。踏む側と逆へ倒す
    const tilt = -beat * (.022 + .035 * pw * (1 - st) + (.17 + .07 * pw) * st) + this.lean; this.bike.root.rotation.z = tilt; this.bike.update(this.roll, ph, this.speed);
    const onBike = v => v.applyAxisAngle(Z, tilt);
    // 腰
    const sit = onBike(SADDLE.clone().add(V(0, .098, .012))), up = V(-beat * -.030, 1.135 + .022 * Math.cos(ph * 2 + .6), .015), hip = sit.lerp(up, st); hip.x += beat * .010 * (1 - st);
    const curl = mix(.66, .84, st) + pw * .05, bob = Math.sin(ph * 2) * .02 * (pw + .3), total = mix(1.02, 1.10, st) + pw * .10 + bob;
    W[HIPS].copy(about(Y, beat * .05 * (1 + st))).multiply(about(Z, beat * (.035 + .05 * st))).multiply(about(X, curl)); P[HIPS].copy(hip);
    const bx = -beat * .05 * st - this.lean * .3;
    SPINE.forEach((n, i) => { const u = (i + 1) / 3; this.fk(n, about(Z, bx * u + this.lean * .4 * u).multiply(about(Y, -beat * .05 * u)).multiply(about(X, mix(curl, total, u)))); });
    const chest = W[SPINE[2]], look = about(Y, this.yaw).multiply(about(X, this.pitch + .06 + bob * .6)).multiply(about(Z, -beat * .045 * (st + pw * .5) + this.yaw * .10));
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
      const e = reach(P[ua], off[la].length(), off[ha].length(), wrist, V(k * (.62 + .1 * st), -.62, -.35)), rx = V(k, 0, 0), rz = V(0, 0, -1);
      const uq = turn(e.d1, e.side, rx, rz), lq = turn(e.d2, e.side, rx, rz); lq.slerp(Q().setFromUnitVectors(V(k, 0, 0).applyQuaternion(hq), e.d2).multiply(hq), .5);
      this.fk(ua, uq); this.fk(la, lq); this.fk(ha, hq);
      for (const f of ['Index', 'Middle', 'Ring', 'Little']) for (let j = 1; j < 4; j++) this.fk(B(`${s}_${f}${j}`), W[this.up[B(`${s}_${f}${j}`)]].clone().multiply(about(Z, -k * (f === 'Index' ? [.55, .55, .3] : [.95, 1.1, .7])[j - 1])));
      for (let j = 1; j < 4; j++) this.fk(B(`${s}_Thumb${j}`), W[this.up[B(`${s}_Thumb${j}`)]].clone().multiply(about(Y, k * [.25, .35, .3][j - 1])).multiply(about(Z, -k * .25)));
    }
    for (const b of this.list) { const n = b.name, p = this.up[n]; if (p) b.quaternion.copy(W[p]).invert().multiply(W[n]); else { b.quaternion.copy(W[n]); b.position.copy(P[n]); } }
    // 顔
    const t = this.t; if (t > this.blinkAt + .16) this.blinkAt = t + 1.4 + rnd() * 2.5; const bl = clamp(1 - Math.abs(t - this.blinkAt - .08) / .08), pant = .5 + .5 * Math.sin(t * 9);
    for (const n of FACES) this.feel[n] += ((this.mood[n] ?? 0) - this.feel[n]) * (dt < .001 ? 1 : clamp(dt * 11));
    const I = this.mesh.face.morphTargetInfluences; FACES.forEach((n, i) => { const v = n === 'blink' ? bl * (1 - this.feel.joy) : n === 'gasp' ? this.feel.gasp * (.72 + .28 * pant) : this.feel[n]; for (const m of ['face', ...EYES]) this.mesh[m].morphTargetInfluences[i] = v; });
    // 風で後ろへ流れる髪
    const w = clamp(this.speed / 9); this.sway.value.set(.006 * Math.sin(t * 13) - this.yaw * .01, .004 * Math.sin(t * 17), -.020 * w + .007 * w * Math.sin(t * 21)).applyAxisAngle(Y, -this.yaw);
    this.drops.forEach((d, i) => { d.visible = this.sweat > .05; const u = (t * .33 + i * .37) % 1; d.position.copy(d.userData.at).add(V(0, -.018 * u, .002 * u)); d.scale.setScalar(Math.min(1, u * 6) * this.sweat); });
  }
  head(v = V()) { return this.B[HEAD].getWorldPosition(v); }
}
