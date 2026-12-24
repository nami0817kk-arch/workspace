// 3D の選手。体は Quaternius（CC0）、足の運びは UAL（CC0）、打つ動きはここで決めた姿勢を手足の IK でつなぐ。
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { clone as cloneSkinned } from 'three/addons/utils/SkeletonUtils.js';
import body from './body.glb';
import gear from './gear.glb';
import moves from './moves.glb';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
const Q = () => new THREE.Quaternion();
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const smooth = (x, a = 0, b = 1) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };

const glb = bytes => new GLTFLoader().parseAsync(bytes.buffer, '');

// 3段の影
const ramp = new THREE.DataTexture(new Uint8Array([118, 190, 255]), 3, 1, THREE.RedFormat);
ramp.minFilter = ramp.magFilter = THREE.NearestFilter; ramp.needsUpdate = true;
export const toon = (color, more = {}) => new THREE.MeshToonMaterial({ color, gradientMap: ramp, ...more });

// 裏面を黒く押し出した輪郭線
export function ink(w) {
  const m = new THREE.MeshBasicMaterial({ color: 0x1a2028, side: THREE.BackSide });
  m.onBeforeCompile = s => {
    s.vertexShader = s.vertexShader.replace('#include <begin_vertex>', `vec3 transformed = position + normalize(normal) * ${w.toFixed(4)};`);
  };
  m.customProgramCacheKey = () => 'ink' + w;
  return m;
}

// 同じ位置の頂点をまとめてならし、法線も作り直す
function shape(geo, keep, { iters = 0, push = () => 0 }) {
  const src = geo.index.array, pos = geo.attributes.position, tri = [];
  const p = i => V(pos.getX(i), pos.getY(i), pos.getZ(i));
  for (let i = 0; i < src.length; i += 3) {
    const c = p(src[i]).add(p(src[i + 1])).add(p(src[i + 2])).divideScalar(3);
    if (keep(c)) tri.push(src[i], src[i + 1], src[i + 2]);
  }
  const ids = new Map(), of = {}, pts = [];
  for (const i of new Set(tri)) {
    const k = [pos.getX(i), pos.getY(i), pos.getZ(i)].map(x => Math.round(x * 2e4)).join();
    if (!ids.has(k)) { ids.set(k, pts.length); pts.push(p(i)); }
    of[i] = ids.get(k);
  }
  const near = pts.map(() => new Set()), edges = new Map();
  for (let i = 0; i < tri.length; i += 3) for (let e = 0; e < 3; e++) {
    const a = of[tri[i + e]], b = of[tri[i + (e + 1) % 3]];
    near[a].add(b); near[b].add(a);
    const k = a < b ? a + '_' + b : b + '_' + a; edges.set(k, (edges.get(k) || 0) + 1);
  }
  const rim = new Set(); for (const [k, n] of edges) if (n === 1) k.split('_').forEach(x => rim.add(+x));
  let cur = pts.map(x => x.clone());
  for (let k = 0; k < iters; k++) cur = cur.map((x, i) => {
    const ns = [...near[i]].filter(n => !rim.has(i) || rim.has(n)), m = V(0, 0, 0);
    if (!ns.length) return x;
    ns.forEach(n => m.add(cur[n]));
    return x.clone().lerp(m.divideScalar(ns.length), .5);
  });
  const normals = () => {
    const ns = cur.map(() => V(0, 0, 0));
    for (let i = 0; i < tri.length; i += 3) {
      const [a, b, c] = [0, 1, 2].map(e => of[tri[i + e]]);
      const n = cur[b].clone().sub(cur[a]).cross(cur[c].clone().sub(cur[a]));
      ns[a].add(n); ns[b].add(n); ns[c].add(n);
    }
    return ns.map(n => n.normalize());
  };
  let ns = normals();
  cur = cur.map((x, i) => x.clone().addScaledVector(ns[i], push(x)));
  ns = normals();
  const g = geo.clone(), P = pos.clone(), N = geo.attributes.normal.clone();
  for (const i of new Set(tri)) { const c = cur[of[i]], n = ns[of[i]]; P.setXYZ(i, c.x, c.y, c.z); N.setXYZ(i, n.x, n.y, n.z); }
  g.setAttribute('position', P); g.setAttribute('normal', N); g.setIndex(tri);
  return g;
}

let kit;
export async function loadKit() {
  const [b, m, g] = await Promise.all([body, moves, gear].map(glb));
  kit = { body: b.scene, clips: m.animations, gear: g.scene, geo: {} };
}

function racket(color) {
  const g = new THREE.Group(), dark = toon(0x1c232b), line = ink(.006);
  const add = (geo, mat, o = true) => { const m = new THREE.Mesh(geo, mat); m.castShadow = true; g.add(m); if (o) { const b = new THREE.Mesh(geo, line); g.add(b); } return m; };
  // +Y が先。原点は握る所
  add(new THREE.CylinderGeometry(.017, .019, .2, 10).translate(0, .02, 0), toon(0xf4f4f0));
  class Oval extends THREE.Curve { getPoint(t) { const a = t * Math.PI * 2; return V(Math.sin(a) * .128, .44 - Math.cos(a) * .172, 0); } }
  add(new THREE.TubeGeometry(new Oval(), 40, .0125, 8, true), toon(color));
  for (const s of [-1, 1]) add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([V(0, .11, 0), V(s * .014, .17, 0), V(s * .07, .3, 0)]), 8, .011, 8), dark);
  const c = document.createElement('canvas'); c.width = c.height = 128; const x = c.getContext('2d');
  x.strokeStyle = '#fbfbf4'; x.lineWidth = 2;
  for (let i = 4; i < 128; i += 9) { x.beginPath(); x.moveTo(i, 0); x.lineTo(i, 128); x.moveTo(0, i); x.lineTo(128, i); x.stroke(); }
  const s = new THREE.Mesh(new THREE.CircleGeometry(1, 32), new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(c), transparent: true, side: THREE.DoubleSide, opacity: .8 }));
  s.scale.set(.12, .165, 1); s.position.y = .44; g.add(s);
  return g;
}

// ── 姿勢 ──────────────────────────────────────────
// 前（ネット側）が +z、自分の左が +x。床からの高さは m。
// p 腰 [x, 落とす量, z]・py 腰の向き・cy 胸の向き・lean 前かがみ・tilt 横の傾き
// R/L 手の位置、d ラケットの先の向き、f 面の向き、FL/FR 足 [x, 高さ, z, 向き]
const POSE = {
  ready: { p: [0, .13, 0], py: 0, cy: 0, lean: .3, tilt: 0, R: [-.12, 1.0, .42], L: [.1, 1.12, .5], d: [.35, .8, .5], f: [1, 0, -.5], FL: [.3, 0, .02, .2], FR: [-.3, 0, -.02, -.2] },
  // フォア
  fTurn: { p: [-.06, .13, -.05], py: -.85, cy: -.65, lean: .12, tilt: .05, R: [-.52, 1.32, -.3], L: [-.2, 1.3, .42], d: [-.15, .95, -.3], f: [1, 0, 0], FL: [.12, .02, .22, -.5], FR: [-.34, 0, -.16, -1.3] },
  fDrop: { p: [-.05, .22, 0], py: -.65, cy: -.55, lean: .14, tilt: .12, R: [-.62, .86, -.36], L: [.05, 1.22, .5], d: [-.35, -.35, -.87], f: [.4, -.8, .2], FL: [.16, 0, .36, -.2], FR: [-.34, 0, -.16, -1.2] },
  fHit: { p: [.04, .12, .14], py: .12, cy: .15, lean: .1, tilt: .1, R: [-.52, 1.0, .5], L: [.38, 1.2, .16], d: [-.96, -.08, .22], f: [0, 0, 1], FL: [.16, 0, .36, .1], FR: [-.32, .05, -.1, -.6] },
  fUp: { p: [.06, .08, .18], py: .5, cy: .4, lean: .05, tilt: -.02, R: [-.08, 1.55, .62], L: [.42, 1.3, .0], d: [-.25, .75, .6], f: [.6, -.5, .6], FL: [.16, 0, .36, .3], FR: [-.26, .1, 0, -.2] },
  fEnd: { p: [.06, .09, .2], py: .75, cy: .5, lean: .06, tilt: -.05, R: [.32, 1.5, .28], L: [.36, 1.4, .2], d: [.45, -.1, -.88], f: [0, 1, 0], FL: [.16, 0, .36, .4], FR: [-.2, .1, .1, .1] },
  // 両手バック
  bTurn: { p: [.05, .14, -.04], py: .9, cy: .7, lean: .14, tilt: -.04, R: [.42, 1.12, -.05], L: [.46, 1.16, -.13], d: [.25, .8, -.5], f: [-1, 0, 0], FL: [.32, 0, -.16, 1.3], FR: [-.06, .02, .26, .7] },
  bDrop: { p: [.05, .22, 0], py: .75, cy: .6, lean: .16, tilt: -.1, R: [.4, .84, -.05], L: [.45, .84, -.14], d: [.35, -.4, -.85], f: [-.4, -.8, .2], FL: [.32, 0, -.16, 1.2], FR: [-.1, 0, .4, .5] },
  bHit: { p: [-.02, .13, .14], py: .1, cy: .05, lean: .12, tilt: -.08, R: [.2, .98, .52], L: [.3, .99, .54], d: [.96, -.05, .24], f: [0, 0, 1], FL: [.32, .04, -.1, .7], FR: [-.1, 0, .4, .1] },
  bEnd: { p: [-.05, .09, .18], py: -.55, cy: -.45, lean: .06, tilt: .02, R: [-.32, 1.46, .3], L: [-.24, 1.5, .34], d: [-.5, .1, -.85], f: [0, 1, 0], FL: [.26, .1, .05, 0], FR: [-.1, 0, .4, -.3] },
  // サーブ
  sToss: { p: [0, .12, .02], py: -1.0, cy: -.35, lean: -.05, tilt: 0, R: [-.42, 1.0, -.25], L: [.2, 1.75, .45], d: [-.2, -.2, -.95], f: [1, 0, 0], FL: [.08, 0, .28, -.7], FR: [-.14, 0, -.2, -1.5] },
  sTrophy: { p: [.02, .24, .1], py: -.9, cy: -.45, lean: -.28, tilt: -.25, R: [-.42, 1.62, -.22], L: [.16, 2.0, .3], d: [.25, .95, -.1], f: [.6, 0, .6], FL: [.08, 0, .28, -.6], FR: [-.06, .05, .02, -1.2] },
  sDrop: { p: [.04, -.02, .22], py: -.4, cy: -.2, lean: -.12, tilt: -.25, R: [-.34, 1.72, -.08], L: [.3, 1.5, .35], d: [-.1, -.95, -.25], f: [1, 0, 0], FL: [.08, .14, .3, -.3], FR: [-.08, .2, .02, -.9] },
  sHit: { p: [.06, -.2, .38], py: .1, cy: .15, lean: .12, tilt: -.3, R: [-.16, 2.3, .55], L: [.18, 1.35, .45], d: [-.05, .95, .28], f: [0, -.2, 1], FL: [.1, .3, .3, 0], FR: [-.1, .34, -.1, -.4] },
  sEnd: { p: [.04, .16, .55], py: .55, cy: .4, lean: .55, tilt: 0, R: [.3, .75, .9], L: [.3, 1.1, .75], d: [.45, -.5, -.7], f: [0, 1, 0], FL: [.1, 0, .62, .2], FR: [-.15, .28, -.2, 0] },
  // ガッツポーズ・うなだれ
  fist: { p: [0, .2, 0], py: .15, cy: .1, lean: .22, tilt: 0, R: [-.45, .8, .05], L: [.2, 1.32, .42], d: [-.4, -.6, .5], f: [1, 0, 0], FL: [.36, 0, .16, .3], FR: [-.34, 0, -.1, -.4] },
  slump: { p: [0, .1, -.02], py: 0, cy: 0, lean: .5, tilt: 0, R: [-.3, .72, .25], L: [.26, .74, .25], d: [-.1, -.9, .3], f: [1, 0, 0], FL: [.24, 0, 0, .2], FR: [-.24, 0, 0, -.2] },
};
// 当たる瞬間が 0 秒
export const STROKE = {
  fore: [[-.75, 'ready'], [-.42, 'fTurn'], [-.13, 'fDrop'], [0, 'fHit'], [.13, 'fUp'], [.32, 'fEnd'], [.62, 'fEnd'], [1.05, 'ready']],
  back: [[-.75, 'ready'], [-.42, 'bTurn'], [-.13, 'bDrop'], [0, 'bHit'], [.26, 'bEnd'], [.55, 'bEnd'], [1.0, 'ready']],
  serve: [[-1.7, 'ready'], [-.95, 'sToss'], [-.4, 'sTrophy'], [-.12, 'sDrop'], [0, 'sHit'], [.3, 'sEnd'], [.55, 'sEnd'], [1.1, 'ready']],
  fist: [[-.4, 'ready'], [0, 'fist'], [9, 'fist']],
  slump: [[-.6, 'ready'], [0, 'slump'], [9, 'slump']],
};
const flat = o => [...o.p, o.py, o.cy, o.lean, o.tilt, ...o.R, ...o.L, ...o.d, ...o.f, ...o.FL, ...o.FR];
const F = Object.fromEntries(Object.entries(POSE).map(([k, v]) => [k, flat(v)]));
function sample(kind, t) {
  const K = STROKE[kind]; t = clamp(t, K[0][0], K.at(-1)[0]);
  let i = 0; while (i < K.length - 2 && t > K[i + 1][0]) i++;
  const [t0, a] = K[i], [t1, b] = K[i + 1], u = (t - t0) / (t1 - t0), h = t1 - t0;
  // 速さの続く曲線（Catmull-Rom）。止まる姿の前後は 0
  const m = (j, n) => { if (j <= 0 || j >= K.length - 1) return 0; const [ta, pa] = K[j - 1], [tb, pb] = K[j + 1]; return K[j][1] === pa || K[j][1] === pb ? 0 : (F[pb][n] - F[pa][n]) / (tb - ta); };
  const u2 = u * u, u3 = u2 * u;
  return F[a].map((x, n) => (2 * u3 - 3 * u2 + 1) * x + (u3 - 2 * u2 + u) * h * m(i, n) + (3 * u2 - 2 * u3) * F[b][n] + (u3 - u2) * h * m(i + 1, n));
}

const UP = V(0, 1, 0), _m = new THREE.Matrix4();
const setWorld = (bone, q) => { bone.quaternion.copy(bone.parent.getWorldQuaternion(Q()).invert().multiply(q)); bone.updateMatrixWorld(true); };
const turnWorld = (bone, q) => setWorld(bone, q.clone().multiply(bone.getWorldQuaternion(Q())));
const wp = b => b.getWorldPosition(V(0, 0, 0));
// 上・中・先の3点を、pole の側へ曲げて目標へ届かせる
function reach(a, b, c, goal, pole) {
  const A = wp(a), l1 = A.distanceTo(wp(b)), l2 = wp(b).distanceTo(wp(c));
  const dir = goal.clone().sub(A), d = clamp(dir.length(), Math.abs(l1 - l2) + .01, (l1 + l2) * .995); dir.normalize();
  const k = Math.acos(clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1));
  const side = pole.clone().addScaledVector(dir, -pole.dot(dir)).normalize();
  const elbow = A.clone().addScaledVector(dir, Math.cos(k) * l1).addScaledVector(side, Math.sin(k) * l1);
  turnWorld(a, Q().setFromUnitVectors(wp(b).sub(A).normalize(), elbow.clone().sub(A).normalize()));
  const B = wp(b), end = A.clone().addScaledVector(dir, d);
  turnWorld(b, Q().setFromUnitVectors(wp(c).sub(B).normalize(), end.sub(B).normalize()));
}

export class Player {
  constructor({ shirt = 0xffffff, shorts = 0xffffff, skin = [1, 1, 1], hair = 0x17171c, frame = 0x1c232b, spiky = false, line = .009 }) {
    this.root = new THREE.Group();
    const s = this.model = cloneSkinned(kit.body); this.root.add(s);
    this.B = {}; s.traverse(o => { if (o.isBone) this.B[o.name] = o; });
    s.updateMatrixWorld(true);
    let main; const heads = [];
    s.traverse(o => { if (o.isMesh) (o.material.name === 'MI_Superhero_Male' ? main = o : heads.push(o)); });
    const sk = main.skeleton, G = kit.geo, rest = main.geometry;
    // 腕を横に広げた姿勢での場所で分ける
    const arm = c => Math.abs(c.x) > .2 && c.y > 1.2;
    const inShirt = c => c.y > .9 && c.y < 1.53 && Math.abs(c.x) < .36 && (c.y > 1.2 || Math.abs(c.x) < .25) && !(c.y > 1.5 && Math.abs(c.x) < .07);
    const shoe = c => c.y < .095, sock = c => c.y >= .085 && c.y < .23;
    if (!G.skin) {
      G.skin = shape(rest, c => !(c.y > 1.0 && c.y < 1.56 && Math.abs(c.x) < .335 && !(c.y > 1.5 && Math.abs(c.x) < .075)) && !(c.y > .72 && c.y <= 1.0 && !arm(c)) && !shoe(c), { iters: 0, push: c => c.y > 1.52 || Math.abs(c.x) > .7 || c.y < .25 ? 0 : -.007 });
      G.shirt = shape(rest, inShirt, { iters: 22, push: x => Math.abs(x.x) > .2 ? .016 + .022 * smooth(Math.abs(x.x), .22, .36) : .014 + .034 * smooth(1.2 - x.y, 0, .28) });
      G.shoe = shape(rest, shoe, { iters: 10, push: () => .017 });
      G.sock = shape(rest, sock, { iters: 3, push: () => .009 });
      G.trunks = null; kit.gear.traverse(o => { if (o.isMesh && o.geometry.attributes.skinIndex) { G.trunks = o.geometry; G.trunksBones = o.skeleton.bones.map(b => b.name); G.trunksInv = o.skeleton.boneInverses; } });
    }
    const wear = (geo, mat, w = line, skel = sk) => {
      for (const m of w ? [mat, ink(w)] : [mat]) {
        const x = new THREE.SkinnedMesh(geo, m); x.frustumCulled = false; x.castShadow = x.receiveShadow = m === mat;
        main.parent.add(x); x.bind(skel, main.bindMatrix);
      }
    };
    main.visible = false;
    const tex = main.material.map;
    const skinMat = toon(new THREE.Color(...skin), { map: tex });
    // 筋肉の描き込みを肌の色へ寄せる
    skinMat.onBeforeCompile = x => { x.fragmentShader = x.fragmentShader.replace('#include <map_fragment>', '#include <map_fragment>\n vec3 base = vec3(.80,.52,.38); diffuseColor.rgb = mix(diffuseColor.rgb, diffuse * base, .72);'); };
    const shirtMat = toon(shirt, { side: THREE.DoubleSide }), shortsMat = toon(shorts, { side: THREE.DoubleSide }), hairMat = toon(hair, { side: THREE.DoubleSide });
    // 相手ごとに色を替える
    this.paint = (a, b, c) => { shirtMat.color.set(a); shortsMat.color.set(b); hairMat.color.set(c); };
    wear(G.skin, skinMat);
    wear(G.shirt, shirtMat);
    wear(G.trunks, shortsMat, line, new THREE.Skeleton(G.trunksBones.map(n => this.B[n]), G.trunksInv));
    wear(G.sock, toon(0xffffff));
    const collar = new THREE.Mesh(new THREE.TorusGeometry(.078, .021, 8, 24).rotateX(Math.PI / 2 + .28).translate(0, 1.512, -.018), shirtMat), cl = new THREE.Mesh(collar.geometry, ink(.006));
    collar.scale.set(1.12, 1.1, 1); collar.position.y = -.15; collar.updateMatrix(); s.add(collar); s.updateMatrixWorld(true); this.B.spine_03.attach(collar); collar.add(cl); wear(G.shoe, toon(0xf4f6f8));
    // 髪・目・眉は頭へ
    for (const h of heads) {
      const n = h.material.name;
      if (h.isSkinnedMesh) { h.frustumCulled = false; if (n === 'MI_Hair_1') h.material = hairMat; continue; }
      if (n !== 'MI_Hair_1.001') { h.visible = false; continue; }
      h.updateMatrixWorld(true);
      this.B.Head.attach(h); h.material = hairMat; h.castShadow = true;
      const o = new THREE.Mesh(h.geometry, ink(.007)); h.add(o);
    }
    if (spiky) {
      // とがった毛束。後ろ姿でも絵の髪型と同じに見せる
      const tuft = new THREE.Group(), mat = hairMat, o = ink(.007), c = V(0, 1.735, -.012);
      for (const [az, el, len] of [[0, 1.4, .1], [.6, 1.0, .13], [-.6, 1.0, .13], [1.5, .8, .12], [-1.5, .8, .12], [2.3, .75, .13], [-2.3, .75, .13], [3.14, .85, .13], [2.7, .3, .12], [-2.7, .3, .12], [3.14, .2, .12], [1.9, .25, .1], [-1.9, .25, .1], [2.9, -.2, .1], [-2.9, -.2, .1], [.25, .75, .12], [-.3, .72, .12], [2.2, 1.2, .12], [-2.2, 1.2, .12]]) {
        const d = V(Math.sin(az) * Math.cos(el), Math.sin(el), Math.cos(az) * Math.cos(el)), tip = d.clone().add(V(.12 * Math.sin(az * 3), -.35, .1)).normalize();
        const g = new THREE.ConeGeometry(.044, len, 7).translate(0, len / 2 - .02, 0).applyQuaternion(Q().setFromUnitVectors(UP, tip)).translate(...c.clone().addScaledVector(d, .082).toArray());
        const m = new THREE.Mesh(g, mat); m.castShadow = true; tuft.add(m, new THREE.Mesh(g, o));
      }
      const hs = this.B.Head.scale.x; this.B.Head.scale.setScalar(1); s.add(tuft); s.updateMatrixWorld(true); this.B.Head.attach(tuft); this.B.Head.scale.setScalar(hs);
    }
    this.racket = racket(frame); this.root.add(this.racket);
    this.mix = new THREE.AnimationMixer(s); this.act = {};
    for (const c of kit.clips) { const a = this.mix.clipAction(c); a.play(); a.setEffectiveWeight(0); this.act[c.name] = a; }
    this.pos = this.root.position; this.face = 0; this.run = 0; this.dir = 0; this.speed = 0; this.kind = 'fore'; this.t = 9; this.reachX = 0; this.w = 1;
    this.restP = this.B.pelvis.position.clone();
    this.rest = Object.values(this.B).map(b => [b, b.quaternion.clone(), b.position.clone()]);
    this.ankle = wp(this.B.foot_l).y;
    this.B.Head.scale.setScalar(1.1);
  }
  swing(kind, before) { this.kind = kind; this.t = -before; }
  // 打つ手の先（面の中心）の場所
  head() { return this.racket.localToWorld(V(0, .44, 0)); }

  update(dt) {
    this.t += dt;
    const B = this.B, root = this.root;
    root.rotation.set(0, this.face, 0); root.updateMatrixWorld(true);
    // 1. 足の運び（走る・歩く）
    const v = this.speed, wr = smooth(v, .15, 1.2), sp = smooth(v, 3.6, 5.6);
    this.act.Idle_Loop.setEffectiveWeight(1 - wr);
    this.act.Jog_Fwd_Loop.setEffectiveWeight(wr * (1 - sp)); this.act.Sprint_Loop.setEffectiveWeight(wr * sp); this.act.Walk_Loop.setEffectiveWeight(0);
    this.act.Jog_Fwd_Loop.timeScale = clamp(v / 3.2, .75, 1.5); this.act.Sprint_Loop.timeScale = clamp(v / 5.6, .8, 1.3);
    this.mix.update(dt);
    // 走る向きへ体を回す（ネットを背にはしない）
    const loco = this.rest.map(([b]) => [b.quaternion.clone(), b.position.clone()]);
    const yaw = Q().setFromAxisAngle(UP, this.dir);
    // 2. 打つ姿勢
    for (const [b, q, p] of this.rest) { b.quaternion.copy(q); b.position.copy(p); }
    root.updateMatrixWorld(true);
    const a = sample(this.kind, this.t), g = (i, n = 3) => a.slice(i, i + n);
    const toW = v => root.localToWorld(V(...v)), rq = root.getWorldQuaternion(Q());
    const axis = (x, y, z, r) => Q().setFromAxisAngle(V(x, y, z).applyQuaternion(rq), r);
    const pel = B.pelvis, pw = wp(pel).add(V(a[0], -a[1], a[2]).applyQuaternion(rq));
    pel.position.copy(pel.parent.worldToLocal(pw)); pel.updateMatrixWorld(true);
    turnWorld(pel, axis(0, 1, 0, a[3])); turnWorld(pel, Q().setFromAxisAngle(V(1, 0, 0).applyQuaternion(rq).applyAxisAngle(UP, a[3] * .5), a[5] * .35));
    for (const n of ['spine_01', 'spine_02', 'spine_03']) {
      turnWorld(B[n], axis(0, 1, 0, a[4] / 3)); turnWorld(B[n], axis(1, 0, 0, a[5] * .22)); turnWorld(B[n], axis(0, 0, 1, a[6] / 3));
    }
    for (const [n, o, s] of [['l', 19, 1], ['r', 23, -1]]) {
      const goal = toW([a[o], a[o + 1] + this.ankle, a[o + 2]]);
      const keep = B['foot_' + n].getWorldQuaternion(Q());
      reach(B['thigh_' + n], B['calf_' + n], B['foot_' + n], goal, V(s * .15 + Math.sin(a[o + 3]), 0, Math.cos(a[o + 3])).applyQuaternion(rq));
      // 足は床に平らに。持ち上がった分だけつま先を下げる
      const base = this.rest.find(r => r[0] === B['foot_' + n]); if (!this['f' + n]) this['f' + n] = keep;
      const flatQ = rq.clone().multiply(Q().setFromAxisAngle(UP, a[o + 3])).multiply(this.footRest(n));
      setWorld(B['foot_' + n], axis(1, 0, 0, clamp(a[o + 1] * 4, 0, .8)).multiply(flatQ));
    }
    const chest = B.spine_03.getWorldQuaternion(Q());
    // 顔は前を見る
    const look = rq.clone().multiply(this.headRest()); B.neck_01.quaternion.slerp(B.neck_01.quaternion, 1);
    setWorld(B.Head, B.Head.getWorldQuaternion(Q()).slerp(Q().setFromAxisAngle(V(1, 0, 0).applyQuaternion(rq), .08).multiply(look), .8));
    const d = V(...g(13)).normalize().applyQuaternion(rq), f = V(...g(16)).normalize().applyQuaternion(rq);
    const twist = a[3] + a[4];
    const R = toW(g(7)), L = toW(g(10));
    const poleR = V(-.75, -.75, -.35).applyAxisAngle(UP, twist * .6).applyQuaternion(rq), poleL = V(.75, -.75, -.3).applyAxisAngle(UP, twist * .6).applyQuaternion(rq);
    reach(B.upperarm_r, B.lowerarm_r, B.hand_r, R, poleR); reach(B.upperarm_l, B.lowerarm_l, B.hand_l, L, poleL);
    // 3. 混ぜる。打っていないときは走りの足＋構えの上体
    const strokeW = Math.max(smooth(this.t, STROKE[this.kind][0][0], STROKE[this.kind][0][0] + .3) * (1 - smooth(this.t, STROKE[this.kind].at(-1)[0] - .35, STROKE[this.kind].at(-1)[0])), 1 - wr);
    this.w += (strokeW - this.w) * clamp(dt * 14);
    const legs = /thigh|calf|foot|ball|pelvis/;
    this.rest.forEach(([b], i) => {
      const [q, p] = loco[i];
      if (b.name === 'pelvis') { b.position.lerpVectors(p, b.position.clone(), this.w); const qq = yawed(b, q, yaw, rq); b.quaternion.copy(qq.slerp(b.quaternion, this.w)); return; }
      const k = legs.test(b.name) ? this.w : Math.max(this.w, .55);
      b.quaternion.copy(q.clone().slerp(b.quaternion, k));
    });
    root.updateMatrixWorld(true);
    // 4. ラケット。握りこぶしの中に置く
    const hand = wp(B.hand_r), mid = B.middle_01_r ? wp(B.middle_01_r) : hand;
    const y = d.clone(), z = f.clone().addScaledVector(y, -f.dot(y)).normalize(), x = y.clone().cross(z);
    const rw = Q().setFromRotationMatrix(_m.makeBasis(x, y, z));
    // 手のひらで握る：素の姿勢（指が横、手のひらが下、親指側が前）を、柄の向きに合わせる
    for (const [s, k] of this.kind === 'back' && this.w > .5 ? [['r', -1], ['l', 1]] : [['r', -1]]) {
      const h = B['hand_' + s], fore = wp(h).sub(wp(B['lowerarm_' + s])).normalize(), fing = fore.clone().addScaledVector(y, -fore.dot(y));
      if (fing.length() < .25) fing.addScaledVector(f, .5); fing.normalize();
      const X = fing.clone().multiplyScalar(k), Y = y.clone().cross(X);
      const full = Q().setFromRotationMatrix(_m.makeBasis(X, Y, y)).multiply((this.hand0 ||= {})[s] ||= this.restWorld(h));
      const free = h.getWorldQuaternion(Q()); setWorld(h, free.slerp(full, .8));
    }
    mid.copy(B.middle_01_r ? wp(B.middle_01_r) : hand); void rw;
    this.racket.position.copy(root.worldToLocal(hand.lerp(mid, .85))); this.racket.quaternion.copy(rq.clone().invert().multiply(rw));
    for (const s of ['l', 'r']) for (const n of ['index', 'middle', 'ring', 'pinky']) for (const k of ['01', '02', '03']) { const b = B[`${n}_${k}_${s}`]; if (b) this.curl(b, s, s === 'r' || this.kind === 'back' || this.kind === 'fist' ? 1.2 : .35); }
    this.racket.updateMatrixWorld(true);
  }
  curl(b, s, r) {
    const c = (this.cu ||= new Map()); if (!c.has(b)) c.set(b, V(0, 0, s === 'r' ? 1 : -1).applyQuaternion(this.restWorld(b).invert()));
    b.quaternion.copy(this.rest.find(x => x[0] === b)[1]).multiply(Q().setFromAxisAngle(c.get(b), r));
  }
  footRest(n) { return (this.fr ||= {})[n] ||= this.restWorld(this.B['foot_' + n]); }
  headRest() { return this.hr ||= this.restWorld(this.B.Head); }
  // 素の姿勢での、根元から見た向き
  restWorld(b) {
    const save = this.rest.map(([x]) => x.quaternion.clone());
    this.rest.forEach(([x, q]) => x.quaternion.copy(q)); this.root.updateMatrixWorld(true);
    const q = this.root.getWorldQuaternion(Q()).invert().multiply(b.getWorldQuaternion(Q()));
    this.rest.forEach(([x], i) => x.quaternion.copy(save[i])); this.root.updateMatrixWorld(true);
    return q;
  }
}
function yawed(b, q, yaw, rq) {
  const parent = b.parent.getWorldQuaternion(Q()), w = parent.clone().multiply(q);
  const y = rq.clone().multiply(yaw).multiply(rq.clone().invert());
  return parent.invert().multiply(y.multiply(w));
}
