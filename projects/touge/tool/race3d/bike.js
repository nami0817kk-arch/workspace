// ロードバイクとヘルメット。前が +z、左が +x、地面が y=0。形は全部ここで作る（素材ファイルなし）。
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { V, cel, ink, canvas, clamp, ease, rnd } from './look.js';

export const WHEEL = .335, REAR = V(0, WHEEL, -.41), FRONT = V(0, WHEEL, .585), BB = V(0, .27, 0), CRANK = .17;
export const HOOD = V(.205, .925, .475), SADDLE = V(0, .975, -.215);
const YA = V(0, 1, 0), M4 = new THREE.Matrix4();
const rested = g => { g = g.index ? g : g; g.setAttribute('_rest', g.attributes.position.clone()); return g; };
const lowPoly = { on: false };
const pack = (...g) => rested(mergeGeometries(g.map(x => { const y = x.index ? x.toNonIndexed() : x; for (const n of Object.keys(y.attributes)) if (n !== 'position' && n !== 'normal') y.deleteAttribute(n); return y; })));
// A から B への管。断面は前後に d、左右に w の楕円
function tube(a, b, w0, d0, w1 = w0, d1 = d0, seg = 14) {
  if (lowPoly.on) seg = 6;
  const L = b.clone().sub(a), g = new THREE.CylinderGeometry(1, 1, L.length(), seg, 1), p = g.attributes.position, n = g.attributes.normal;
  for (let i = 0; i < p.count; i++) { const u = p.getY(i) / L.length() + .5, w = w0 + (w1 - w0) * u, d = d0 + (d1 - d0) * u; const nx = n.getX(i) / w, nz = n.getZ(i) / d, k = Math.hypot(nx, nz) || 1; if (Math.abs(n.getY(i)) < .5) n.setXYZ(i, nx / k, 0, nz / k); p.setX(i, p.getX(i) * w); p.setZ(i, p.getZ(i) * d); }
  const y = L.normalize(), x = V(1, 0, 0).addScaledVector(y, -y.x).normalize(), z = x.clone().cross(y); return g.applyMatrix4(M4.makeBasis(x, y, z).setPosition(a.clone().add(b).multiplyScalar(.5)));
}
export const curve = (pts, r, n = 30, seg = 10) => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts, false, 'catmullrom', .5), lowPoly.on ? Math.ceil(n / 3) : n, r, lowPoly.on ? 5 : seg);
const ball = (p, x, y = x, z = x) => new THREE.SphereGeometry(1, lowPoly.on ? 6 : 14, lowPoly.on ? 5 : 10).scale(x, y, z).translate(p.x, p.y, p.z);
const disc = (x, y, z, r, w, seg = 28) => new THREE.CylinderGeometry(r, r, w, lowPoly.on ? 8 : seg).rotateZ(Math.PI / 2).translate(x, y, z);
const flip = p => V(-p.x, p.y, p.z);

function shapes() {
  const ST = V(0, .775, -.155), SP = V(0, .945, -.207), HT = V(0, .815, .375), HB = V(0, .665, .428), CROWN = V(0, .64, .437), r = REAR;
  const frame = pack(tube(HT, HB, .021, .027, .023, .030), tube(V(0, .69, .418), BB, .024, .034, .030, .036), tube(V(0, .79, .384), ST.clone().add(V(0, -.012, 0)), .016, .022, .015, .017), tube(BB, ST, .021, .024, .016, .022),
    ball(BB, .043, .036, .040), ...[1, -1].flatMap(k => [tube(V(k * .026, BB.y, -.03), V(k * .062, r.y, r.z), .010, .017, .007, .011), tube(V(k * .010, .735, -.140), V(k * .062, r.y, r.z), .007, .013, .006, .009),
      tube(V(k * .024, .655, .432), V(k * .052, .50, .487), .011, .023, .010, .020), tube(V(k * .052, .50, .487), V(k * .050, FRONT.y, FRONT.z), .010, .020, .007, .010)]), ball(CROWN, .032, .024, .034));
  // 黒い部品：ハンドル・ブラケット・サドル・シートポスト
  const bar = [V(0, .872, .438), V(.10, .873, .436), V(.175, .876, .436), V(.203, .880, .462), V(.207, .876, .520), V(.208, .838, .553), V(.210, .790, .540), V(.212, .762, .495), V(.212, .758, .440)];
  const hood = k => [tube(V(k * .206, .882, .478), V(k * .204, .905, .545), .0165, .020, .0155, .020), ball(V(k * .204, .918, .562), .0155, .026, .018), curve([V(k * .204, .905, .568), V(k * .206, .865, .595), V(k * .212, .815, .590), V(k * .220, .775, .575)], .0065, 12, 6)];
  const saddle = new THREE.SphereGeometry(1, lowPoly.on ? 10 : 28, lowPoly.on ? 6 : 16), p = saddle.attributes.position;
  for (let i = 0; i < p.count; i++) { const z = p.getZ(i), w = .018 + .052 * ease((.15 - z) / 1.0); p.setXYZ(i, p.getX(i) * w, SADDLE.y - .012 + p.getY(i) * (p.getY(i) > 0 ? .014 : .026) + .010 * Math.max(0, -z - .4), SADDLE.z + z * .135); } saddle.computeVertexNormals();
  const dark = pack(tube(V(0, .77, -.153), SP, .0135, .019), saddle, tube(V(0, .845, .366), V(0, .874, .440), .017, .017), ball(V(0, .845, .366), .020, .022, .020), disc(0, .872, .438, .020, .05),
    curve(bar, .0155, 40), curve(bar.map(flip), .0155, 40), ...hood(1), ...hood(-1), tube(V(0, .884, .468), V(0, .886, .545), .013, .008), new THREE.BoxGeometry(.048, .011, .078).rotateX(-.28).translate(0, .897, .566),
    ...[1, -1].flatMap(k => [disc(k * .03, r.y, r.z, .021, .05, 14), disc(k * .025, FRONT.y, FRONT.z, .017, .05, 14)]), tube(V(-.072, .32, -.425), V(-.072, .205, -.385), .010, .017), disc(-.072, .205, -.385, .026, .01, 16), disc(-.072, .270, -.405, .026, .01, 16));
  const bottle = pack(tube(V(0, .385, .115), V(0, .545, .27), .0355, .0355), tube(V(0, .545, .27), V(0, .572, .297), .024, .024), tube(V(0, .43, -.052), V(0, .60, -.108), .0355, .0355), tube(V(0, .60, -.108), V(0, .63, -.118), .024, .024));
  // 車輪。原点が軸
  const lathe = pts => new THREE.LatheGeometry(pts.map(([a, b]) => new THREE.Vector2(a, b)), lowPoly.on ? 24 : 56).rotateZ(Math.PI / 2);
  const tire = pack(new THREE.TorusGeometry(WHEEL - .0135, .0135, lowPoly.on ? 5 : 8, lowPoly.on ? 28 : 64).rotateY(Math.PI / 2)), rim = pack(lathe([[.263, 0], [.268, -.007], [.290, -.0125], [.314, -.0125], [.314, .0125], [.290, .0125], [.268, .007], [.263, 0]]));
  const crank = pack(...[1, -1].flatMap(k => [tube(V(k * .062, 0, 0), V(k * .070, CRANK * k, 0), .008, .017, .007, .012), disc(k * .058, 0, 0, .021, .02, 16)]), disc(-.046, 0, 0, .052, .004), ...[0, 1, 2, 3].map(i => tube(V(-.047, 0, 0), V(-.047, Math.cos(i * 1.571 + .5) * .092, Math.sin(i * 1.571 + .5) * .092), .004, .012)));
  const ring = pack(new THREE.TorusGeometry(.1, .0075, 6, lowPoly.on ? 16 : 44).rotateY(Math.PI / 2).translate(-.047, 0, 0));
  const pedal = pack(new THREE.BoxGeometry(.075, .016, .062));
  // チェーン。上と下の列。uv.x が長さ方向
  const path = [V(-.047, .371, -.01), V(-.066, .372, -.43), V(-.072, .335, -.452), V(-.072, .275, -.43), V(-.072, .205, -.36), V(-.050, .170, 0), V(-.047, .215, .085), V(-.047, .30, .096), V(-.047, .371, -.01)], c = new THREE.CatmullRomCurve3(path, false, 'catmullrom', .12);
  return { frame, dark, bottle, tire, rim, crank, ring, pedal, chain: new THREE.TubeGeometry(c, lowPoly.on ? 24 : 90, .0062, lowPoly.on ? 3 : 5) };
}
// スポーク。止まりかけは1本ずつ、速いと流れて見える
const spokes = blur => canvas(512, 512, (g, w) => {
  g.translate(w / 2, w / 2); g.lineCap = 'round';
  if (!blur) for (let i = 0; i < 20; i++) { g.strokeStyle = i % 2 ? '#1b2026' : '#4c565f'; g.lineWidth = 3.4; const a = i * Math.PI / 10, b = a + (i % 4 < 2 ? .28 : -.28); g.beginPath(); g.moveTo(Math.cos(b) * 20, Math.sin(b) * 20); g.lineTo(Math.cos(a) * 252, Math.sin(a) * 252); g.stroke(); }
  else for (let i = 0; i < 260; i++) { const a = rnd() * 6.283; g.strokeStyle = `rgba(${rnd() < .5 ? '20,26,32' : '210,220,226'},${.05 + rnd() * .10})`; g.lineWidth = 1 + rnd() * 4; g.beginPath(); g.arc(0, 0, 18 + rnd() * 234, a, a + .5 + rnd() * 1.6); g.stroke(); }
});
let G, spk, spkBlur, links, line;
// 集団用の軽い自転車。部品を1つにまとめ、色は頂点に持たせる
let low; const tinted = list => { const g = pack(...list.map(x => x[0])), n = g.attributes.position.count, c = new Float32Array(n * 3), k = new THREE.Color(); let i = 0; for (const [x, col] of list) { k.set(col); const m = x.index ? x.index.count : x.attributes.position.count; for (let j = 0; j < m; j++) c.set([k.r, k.g, k.b], i++ * 3); } g.setAttribute('color', new THREE.BufferAttribute(c, 3)); return g; };
export class FarBike {
  constructor({ frame = 0xffffff, accent = 0x12806f } = {}) {
    if (!low) { lowPoly.on = true; low = shapes(); lowPoly.on = false; spkBlur ??= spokes(true); low.wheel = tinted([[low.tire, 0x2b2d33], [low.rim, 0x3a4048]]); low.pair = tinted([[low.crank, 0x343a42], ...[1, -1].map(k => [low.pedal.clone().translate(k * .118, CRANK * k, 0), 0x20242b])]); low.mat = cel(0xffffff, { vertexColors: true, gloss: .2, rim: .6, key: 'far' }); low.spoke = new THREE.MeshBasicMaterial({ map: spkBlur, transparent: true, side: THREE.DoubleSide, depthWrite: false }); }
    const root = this.root = new THREE.Group(), add = (g, to = root) => { const m = new THREE.Mesh(g, low.mat); m.castShadow = true; to.add(m); return m; };
    add(tinted([[low.frame, frame], [low.dark, 0x20242b], [low.bottle, accent], [low.ring, 0xb9c2c8], [low.chain, 0x7b838a]]));
    this.wheels = [REAR, FRONT].map(p => { const w = add(low.wheel); w.position.copy(p); const s = new THREE.Mesh(new THREE.CircleGeometry(.268, 20).rotateY(Math.PI / 2), low.spoke); s.position.copy(p); root.add(s); return w; }); this.crank = add(low.pair); this.crank.position.copy(BB);
  }
  update(roll, ph) { for (const w of this.wheels) w.rotation.x = roll / WHEEL; this.crank.rotation.x = ph; }
}
export class Bike {
  constructor({ frame = 0xffffff, accent = 0x12806f, tape = 0x20242b } = {}) {
    const far = false;
    if (!G) { G = shapes(); spk = spokes(false); spkBlur = spokes(true); links = canvas(64, 8, (g, w, h) => { g.fillStyle = '#5b636b'; g.fillRect(0, 0, w, h); g.fillStyle = '#c9d1d6'; g.fillRect(4, 1, 24, 6); g.fillStyle = '#23282e'; g.fillRect(36, 2, 20, 4); }); links.wrapS = THREE.RepeatWrapping; links.repeat.set(70, 1); line = ink(.62); }
    const root = this.root = new THREE.Group(), acc = { value: new THREE.Color(accent) }, pale = { value: new THREE.Color(frame) };
    const add = (geo, mat, to = root, edge = !far) => { const m = new THREE.Mesh(geo, mat); m.castShadow = true; to.add(m); if (edge) to.add(new THREE.Mesh(geo, line)); return m; };
    const paint = `float e = step(vR.y + vR.z * .9, .60) * step(-.02, vR.z); col = mix(col, uAcc, e); col = mix(col, uAcc, step(vR.z, -.16) * step(.60, vR.y + vR.z * -.15)); float w = vR.y + vR.z * .9; col = mix(col, vec3(.97), step(.60, w) * step(w, .625) * step(-.02, vR.z));`;
    add(G.frame, cel(frame, { paint, uni: { uAcc: acc }, gloss: .55, key: 'frame' })); add(G.dark, cel(tape, { gloss: .3, rim: .9 }));
    add(G.bottle, cel(0xf4f7f6, { paint: 'float b = (vR.y + abs(vR.z) * .6); col = mix(col, uAcc, step(.50, b) * step(b, .60));', uni: { uAcc: acc }, key: 'bottle' }), root, false);
    const rim = cel(0x23282f, { paint: 'float a = atan(vR.y, vR.z), r = length(vR.yz); float k = step(.45, fract(a * .955)) ; col = mix(col, vec3(.93), k * step(.278, r) * step(r, .300));', gloss: .35, rim: .8, key: 'rim' }), tire = cel(0x2b2d33, { rim: .8 });
    this.wheels = [REAR, FRONT].map(p => {
      const g = new THREE.Group(); g.position.copy(p); root.add(g); add(G.tire, tire, g); add(G.rim, rim, g, false);
      const flat = new THREE.CircleGeometry(.268, 40).rotateY(Math.PI / 2), m = t => new THREE.MeshBasicMaterial({ map: t, transparent: true, side: THREE.DoubleSide, depthWrite: false });
      g.userData.a = new THREE.Mesh(flat, m(spk)); g.userData.b = new THREE.Mesh(flat, m(spkBlur)); g.add(g.userData.a, g.userData.b); return g;
    });
    this.crank = new THREE.Group(); this.crank.position.copy(BB); root.add(this.crank); add(G.crank, cel(0x343a42, { gloss: .5, rim: .8 }), this.crank); add(G.ring, cel(0xb9c2c8, { gloss: .6 }), this.crank, false);
    this.pedals = [1, -1].map(() => add(G.pedal, cel(0x20242b), root, false));
    this.links = links.clone(); this.links.needsUpdate = true; root.add(new THREE.Mesh(G.chain, new THREE.MeshBasicMaterial({ map: this.links })));
    // しずく・ほこりなどの足し物は rider.js 側
  }
  // roll=進んだ距離(m) ph=クランクの角度。左のペダルが ph、右が反対側
  update(roll, ph, speed) {
    const a = roll / WHEEL, b = ease((speed - 2.5) / 4); for (const w of this.wheels) { w.rotation.x = a; w.userData.a.material.opacity = 1 - b * .82; w.userData.b.material.opacity = b; }
    this.crank.rotation.x = ph; this.links.offset.x = -(ph * .1 / .0127 / 2) % 1;
    this.pedals.forEach((p, i) => { const q = pedalAt(ph, i ? -1 : 1); p.position.copy(q); });
  }
}
export const pedalAt = (ph, k) => V(k * .118, BB.y + Math.cos(ph) * CRANK * k, BB.z + Math.sin(ph) * CRANK * k);

// ヘルメット。頭の骨からの位置で作る。rider.py の押し込みと同じ形・ふちに合わせる
const HC = V(0, .118, -.012), HR = V(.098, .108, .122), rimY = z => .132 + z * .22;
const shell = {}; // 形は1度だけ作って使い回す
function shellGeo(far) {
  if (shell[far]) return shell[far];
  const U = far ? 40 : 120, W = far ? 12 : 34, pos = [], ix = [], dir = V(), slot = (x, z) => { // 通気の溝。上から見た左右の位置 x、前後 z（-1〜1）
    let m = 0; for (const [c, a, b, w] of [[0, -.05, .80, .085], [.30, -.30, .74, .075], [-.30, -.30, .74, .075], [.58, -.42, .52, .07], [-.58, -.42, .52, .07], [.17, -.86, -.42, .07], [-.17, -.86, -.42, .07], [.45, -.78, -.55, .06], [-.45, -.78, -.55, .06]]) { const e = Math.min(ease((w - Math.abs(x - c * (1 - .25 * z * z))) / .055), ease((z - a) / .14), ease((b - z) / .14)); m = Math.max(m, e); } return m; };
  const mask = [];
  for (let i = 0; i <= W; i++) for (let j = 0; j <= U; j++) {
    const a = j / U * Math.PI * 2, sx = Math.sin(a), cz = Math.cos(a), thick = V(.016, .019, .032 - .014 * cz);
    // ふちの角度を探す：高さが rimY になる所
    let lo = -.6, hi = 1.2; for (let k = 0; k < 18; k++) { const t = (lo + hi) / 2, y = HC.y + Math.sin(t) * (HR.y + thick.y), z = HC.z + Math.cos(t) * cz * (HR.z + thick.z); if (y < rimY(z) - .006 * Math.cos(a * 2)) lo = t; else hi = t; }
    const t = lo + (Math.PI / 2 - lo) * (i / W), c = Math.cos(t), nx = sx * c, nz = cz * c, vent = slot(nx * (1 + .15 * Math.sin(t)), nz) * step2(t - lo), k = 1 - vent * .13, tail = nz < 0 ? 1 + .12 * nz * nz * Math.max(0, Math.sin(t) + .3) : 1;
    pos.push(HC.x + nx * (HR.x + thick.x) * k, HC.y + Math.sin(t) * (HR.y + thick.y) * k, HC.z + nz * (HR.z + thick.z) * k * tail); mask.push(vent, i / W, nx);
    if (i < W && j < U) { const q = i * (U + 1) + j; ix.push(q, q + 1, q + U + 1, q + 1, q + U + 2, q + U + 1); }
  }
  // ふちの裏へ折り返す
  const base = pos.length / 3; for (let j = 0; j <= U; j++) { pos.push((pos[j * 3] - HC.x) * .86 + HC.x, pos[j * 3 + 1] + .004, (pos[j * 3 + 2] - HC.z) * .86 + HC.z); mask.push(0, 0, 0); if (j < U) ix.push(j + 1, j, base + j, j + 1, base + j, base + j + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('_rest', new THREE.Float32BufferAttribute(mask, 3)); g.setIndex(ix); g.computeVertexNormals(); return shell[far] = g;
}
export function helmet({ color = 0xffffff, accent = 0xff8a1f, far = false } = {}) {
  const g = shellGeo(far), o = new THREE.Group(), paint = 'float v = vR.x; col = mix(col, uAcc, step(abs(abs(vR.z) - .43), .045) * step(v, .4)); col = mix(col, uAcc, step(vR.y, .07)); col = mix(col, vec3(.09, .10, .13), smoothstep(.42, .5, v));';
  const m = new THREE.Mesh(g, cel(color, { paint, uni: { uAcc: { value: new THREE.Color(accent) } }, gloss: .3, key: 'helmet' })); m.castShadow = true; o.add(m); if (far) return o; o.add(new THREE.Mesh(g, ink(.8)));
  const strap = cel(0x1c2028); for (const k of [1, -1]) for (const z of [.052, -.028]) { const s = new THREE.Mesh(curve([V(k * .098, .118 + z * .22, z), V(k * .101, .06, z * .55 + .012), V(k * .090, .005, .022), V(k * .045, -.052, .052), V(0, -.060, .058)], .0032, 16, 5), strap); o.add(s); }
  return o;
}
const step2 = x => ease((x - .12) / .1);
