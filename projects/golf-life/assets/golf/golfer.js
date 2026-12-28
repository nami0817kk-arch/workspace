'use strict';
// 打つ人。形は man_名前.js（tool/golf/vrm.py が作る）、ここは骨の動かし方。体の中の向き：前が +x、旗の側（左手）が -z
const man = new T.Group(), figure = new T.Group(); scene.add(man); man.add(figure); figure.scale.setScalar(1.1);
const peer = new T.Group(), peerFig = figure.clone(); scene.add(peer); peer.add(peerFig); peer.visible = false; // 打っていないほうの人
const v = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), quat = () => new T.Quaternion();
let JOINT, REST, bone, LEG, ARM; // dress が男女どちらかの体に差し替える
const Y1 = v(0, 1, 0), Z1 = v(0, 0, 1), basis = (d, p) => { const y = d.clone().normalize(), x = p.clone().addScaledVector(y, -p.dot(y)).normalize(); return new T.Matrix4().makeBasis(x, y, x.clone().cross(y)); };

/* ---------- 体。男女とも、絵1枚・布と肌1回・顔の上に重ねるもの1回で描く ---------- */
const newTint = () => ({ value: [new T.Color('#fff'), new T.Color(), new T.Color(), new T.Color('#f4f6f8')] }); // 絵のまま、シャツ、髪、手袋
// 服のしわ。形は、立ち姿のときの場所で決めるので、動いてもずれない
const CLOTH = `uniform vec3 tint[4], sunDir; uniform float waist; flat varying float vPart; varying vec3 vB;
  float folds(vec3 p) { float a = atan(p.z, p.x + .02), w = sin(p.y * 7. + a * 2.) * 1.6, low = p.y < waist ? 1. : .35 + .65 * smoothstep(waist + .34, waist, p.y); return (sin(p.y * 46. + a * 3. + w) * .5 + sin(p.y * 27. - a * 5. + w * 1.7) * .7 + sin(a * 9. + p.y * 11.) * .5) * low; }
  vec3 crease(vec3 n, vec3 at) { float h = folds(vB) * .0036; vec3 X = dFdx(at), Y = dFdy(at), a = cross(Y, n), b = cross(n, X); float d = dot(X, a); return normalize(abs(d) * n - sign(d) * (dFdx(h) * a + dFdy(h) * b) + n * 1e-9); }
  // 服の仕立て。えり・前立て・ボタン・そで口と、人ごとの柄。wear は えりの高さ・すその高さ・そで口・柄の番号（WEAR）
  uniform vec4 wear; uniform vec3 trim;
  float bandAt(float x, float a, float b) { float w = fwidth(x) * .7 + 1e-5; return smoothstep(a - w, a + w, x) * (1. - smoothstep(b - w, b + w, x)); }
  vec3 tailor(vec3 c, float l) { float az = abs(vB.z), y = vB.y, mid = mix(wear.y, wear.x, .62), body = 1. - smoothstep(.13, .15, az), k = 0., front = step(.0, vB.x);
    if (wear.w < .5) k = max(bandAt(y, mid, mid + .042), bandAt(y, mid - .022, mid - .012)) * body;
    else if (wear.w < 1.5) k = max(bandAt(y + vB.z * .75, mid - .02, mid + .035), bandAt(y + vB.z * .75, mid - .05, mid - .038)) * body;
    else if (wear.w < 2.5) k = bandAt(abs(fract(y * 21.) - .5), -.1, .16) * step(y, wear.x - .05) * .85;
    else if (wear.w < 3.5) c = mix(c, c * .42, bandAt(y, wear.x - .085, 9.));
    else if (wear.w < 4.5) k = bandAt(abs(fract(vB.z * 11. + .5) - .5) + abs(y - mid) * 11., -1., .4) * body * .8;
    else k = (1. - smoothstep(-.002, .002, y - mix(wear.y, wear.x, .38))) * .9;
    k = max(k, bandAt(az, wear.z - .02, 9.)); c = mix(c, trim * l, k);
    float in1 = length(vB.xz + vec2(.035, 0.)), flap = .05 * max(0., 1. - abs(az - .036) / .034) * front; c = mix(c, c * .82, bandAt(az, .013, .0165) * front * bandAt(y, wear.x - .14, 9.));
    for (int i = 0; i < 3; i++) c = mix(c, vec3(.95) * l, 1. - smoothstep(.0045, .0065, length(vec2(vB.z, y - wear.x + .055 + float(i) * .035)) + (1. - front)));
    return mix(c, trim * l * .97, bandAt(y + flap, wear.x - .004, 9.) * (1. - smoothstep(.1, .104, in1))); }
`;
const skinMat = (map, over, tint) => { const m = new T.MeshLambertMaterial(over ? { map, transparent: true, depthWrite: false, side: T.DoubleSide } : { map, alphaTest: .5, side: T.DoubleSide }); m.onBeforeCompile = s => {
  s.uniforms.tint = tint; s.uniforms.sunDir = sunDir; s.uniforms.waist = tint.waist; s.uniforms.wear = tint.wear; s.uniforms.trim = tint.trim; s.vertexShader = 'attribute float part; flat varying float vPart; varying vec3 vB;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvPart = part; vB = position;');
  s.fragmentShader = CLOTH + s.fragmentShader.replace('#include <map_fragment>', '#include <map_fragment>\nint K = int(vPart + .5); if (K == 3) diffuseColor.rgb = vec3(dot(diffuseColor.rgb, vec3(.35))); float raw = dot(diffuseColor.rgb, vec3(.3, .59, .11)); diffuseColor.rgb *= tint[K]; if (K == 1) diffuseColor.rgb = tailor(diffuseColor.rgb, raw); bool cloth = K == 1 || (K == 0 && vB.y < waist);')
    .replace('#include <normal_fragment_maps>', '#include <normal_fragment_maps>\nif (cloth) normal = crease(normal, -vViewPosition);')
    .replace('#include <opaque_fragment>', `vec3 E = normalize(vViewPosition), Lv = normalize((viewMatrix * vec4(sunDir, 0.)).xyz), Hv = normalize(E + Lv); float ndl = dot(normal, Lv), rim = pow(max(0., 1. - max(dot(E, normal), 0.)), 3.);
    outgoingLight = mix(outgoingLight, diffuseColor.rgb * (K == 0 && !cloth ? vec3(1.02, .80, .74) : vec3(.80, .82, .92)), K == 0 && !cloth ? .46 : .24); // 影の側を、暗くしすぎず暖かく
    vec3 up = normalize((viewMatrix * vec4(0., 1., 0., 0.)).xyz); outgoingLight *= mix(cloth ? .62 : .8, 1., smoothstep(-.85, .25, dot(normal, up))); // 下を向いた面は、地面に近いぶん暗い
    outgoingLight += diffuseColor.rgb * rim * mix(vec3(.34, .40, .48), vec3(1.1, 1., .8), smoothstep(-.2, .5, ndl)); // 日の当たる側のふちを光らせる
    if (cloth) { float wv = sin(vB.y * 900.) * sin((vB.x + vB.z) * 900.) * (1. - smoothstep(.0015, .004, fwidth(vB.y) + fwidth(vB.z))); outgoingLight *= (1. + wv * .09) * (1. + folds(vB) * (K == 1 ? .085 : .05)); }
    { float lit = dot(outgoingLight, vec3(.3, .59, .11)) / max(dot(diffuseColor.rgb, vec3(.3, .59, .11)), .01); outgoingLight += diffuseColor.rgb * max(0., (K == 0 && !cloth ? .92 : .7) - lit) * .62; } // 日を背にしても、顔が沈まないように
    if (K == 0 && !cloth) outgoingLight += diffuseColor.rgb * vec3(.20, .07, .04) * smoothstep(-.5, .1, ndl) * smoothstep(.6, .05, ndl);
    else if (K == 2) { vec3 tg = normalize(up - normal * dot(up, normal) + 1e-4); float th = dot(tg, Hv); outgoingLight += (diffuseColor.rgb * 1.5 + .04) * pow(sqrt(max(0., 1. - th * th)), 60.) * smoothstep(0., .5, ndl) * .6; }\n#include <opaque_fragment>`);
}; m.customProgramCacheKey = () => 'man' + !!over; return m; };
function body(d) {
  const tint = Object.assign(newTint(), { waist: { value: d.joints.pel[1] + .02 }, wear: { value: new T.Vector4() }, trim: { value: new T.Color('#f6f4ee') } }), visor = lam('#ffffff', { side: T.DoubleSide });
  const J = Object.fromEntries(Object.entries(d.joints).map(([k, p]) => [k, v(...p)])), bone = {}, all = new T.Group(), skel = MAN.bones.map(([n, a]) => { const b = new T.Bone(); b.position.copy(J[a]); all.add(b); return bone[n] = b; }); figure.add(all);
  const skeleton = new T.Skeleton(skel, MAN.bones.map(([, a]) => new T.Matrix4().makeTranslation(...J[a].clone().negate().toArray()))), F = s => Float32Array.from(bytes(s, Int16Array), a => a / 16000), at = (a, n, k) => new T.BufferAttribute(a, n, k);
  const nr = bytes(d.nr, Int8Array), N = new Int8Array(d.n * 3), part = new Float32Array(d.n); for (let i = 0; i < d.n; i++) { N.set(nr.subarray(i * 4, i * 4 + 3), i * 3); part[i] = nr[i * 4 + 3]; }
  const base = { position: at(F(d.p), 3), normal: at(N, 3, true), uv: at(bytes(d.uv, Uint16Array), 2, true), part: at(part, 1), skinIndex: at(bytes(d.j, Uint8Array), 4), skinWeight: at(bytes(d.w, Uint8Array), 4, true) }, morph = Object.values(d.morph).map(s => { const a = new Float32Array(d.n * 3); a.set(F(s)); return at(a, 3); });
  { let lo = 9, out = 0; for (let i = 0; i < d.n; i++) if (part[i] === 1) { lo = min(lo, base.position.array[i * 3 + 1]); out = max(out, abs(base.position.array[i * 3 + 2])); } tint.wear.value.set(d.joints.neck[1], lo, out, 0); }
  const map = new T.Texture(); map.colorSpace = T.SRGBColorSpace; map.flipY = false; map.anisotropy = 8; const im = new Image(), painted = new Promise(ok => { im.onload = () => { map.image = im; map.needsUpdate = true; ok(); }; im.onerror = ok; }); im.src = d.map;
  const meshes = ['solid', 'over'].map(k => { const g = new T.BufferGeometry(); for (const a in base) g.setAttribute(a, base[a]); g.morphAttributes.position = morph; g.morphTargetsRelative = true; g.setIndex(at(bytes(d[k], Uint16Array), 1)); const m = new T.SkinnedMesh(g, skinMat(map, k === 'over', tint)); m.bind(skeleton, new T.Matrix4()); m.frustumCulled = false; m.castShadow = k === 'solid'; m.renderOrder = k === 'over' ? 2 : 0; all.add(m); return m; });
  { // サンバイザー。髪の外まわりを測って、それに沿わせる
    const P = base.position.array, H = J.head, big = (J.top.y - H.y) / .325, y0 = H.y + .25 * big, M = 72, raw = Array.from({ length: M }, () => []); for (let i = 0; i < d.n; i++) if (part[i] === 2 && abs(P[i * 3 + 1] - y0) < .03 * big) { const x = P[i * 3] - H.x, z = P[i * 3 + 2]; raw[floor((atan2(z, x) / PI + 1) / 2 * M) % M].push(hypot(x, z)); }
    const r = raw.map((_, i) => { const a = []; for (let k = -2; k <= 2; k++) a.push(...raw[(i + k + M) % M]); a.sort((p, q) => p - q); return a[floor(a.length * .97)] ?? .16 * big; }), R = i => { let s = 0; for (let k = -5; k <= 5; k++) s += r[(i + k + M * 2) % M]; return s / 11 + .012; };
    const pts = [], ix = [], row = f => { for (let i = 0; i <= M; i++) { const q = (i / M * 2 - 1) * PI, [e, y] = f(q), k = R(i % M) + e * big; pts.push(cos(q) * k, y0 - H.y + (cos(q) * .02 + y) * big, sin(q) * k); } }, front = q => max(0, cos(q * .92)) ** .7 * (abs(q) < 1.7 ? 1 : 0);
    row(() => [-.004, .03]); row(() => [.004, .024]); row(() => [.006, -.02]); row(q => [.006 + front(q) * .06, -.026 - front(q) * .01]); row(q => [.006 + front(q) * .11, -.034 - front(q) * .028]); row(q => [front(q) * .105, -.04 - front(q) * .028]); row(() => [-.004, -.03]);
    for (let j = 0; j < 6; j++) for (let i = 0; i < M; i++) { const a = j * (M + 1) + i, b = a + M + 1; ix.push(a, a + 1, b, b, a + 1, b + 1); }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pts, 3)); g.setIndex(ix); g.computeVertexNormals(); const cap = new T.Mesh(g, visor); cap.castShadow = true; bone.head.add(cap);
  }
  const REST = {}; for (const [n, a, b] of MAN.bones) REST[n] = [J[a].distanceTo(J[b]), basis(J[b].clone().sub(J[a]), v(1)).invert()];
  return { J, bone, REST, all, meshes, painted, tint, visor, P: [] };
}
const BODY = { boy: body(MAN.boy) }, FACES = Object.keys(MAN.boy.morph);
// その大会に出る人の体だけを読み込む。読めないときは boy で進める
const fetchBody = n => BODY[n] ? BODY[n].painted : new Promise(ok => { const s = document.createElement('script'); s.src = `man_${n}.js`; s.onload = () => { BODY[n] ??= body(MAN[n]); delete MAN[n]; ok(BODY[n].painted); }; s.onerror = ok; document.head.append(s); });
const face = k => { for (const m of now.meshes) FACES.forEach((n, i) => m.morphTargetInfluences[i] = +(n === k)); };

/* ---------- クラブ。握りが原点、先は -y、打つ面は -z ---------- */
const stick = new T.Group(), heads = {}; figure.add(stick);
let shaft;
{
  const add = (g, geo, m, x = 0, y = 0, z = 0, r = 0) => { const o = new T.Mesh(geo, m); o.position.set(x, y, z); o.rotation.x = r; o.castShadow = true; g.add(o); return o; }, metal = new T.MeshPhongMaterial({ color: '#b9c4cc', specular: '#ffffff', shininess: 90 }), dark = lam('#23282e'), paint = new T.MeshPhongMaterial({ color: '#c8281e', specular: '#ffb0a0', shininess: 110 });
  shaft = add(stick, new T.CylinderGeometry(.0085, .006, 1, 10), metal); add(stick, new T.CylinderGeometry(.0145, .011, .17, 10), dark, 0, -.04);
  const wood = heads.wood = new T.Group(), w = add(wood, new T.SphereGeometry(1, 24, 16), paint, .045, .032, .035); w.scale.set(.072, .036, .06); add(wood, new T.SphereGeometry(1, 20, 10), metal, .045, .024, .035).scale.set(.069, .03, .058); add(wood, new T.BoxGeometry(.1, .05, .012), dark, .045, .03, -.02); add(wood, new T.CylinderGeometry(.009, .012, .06, 10), dark, 0, .055, .005);
  const s = new T.Shape(); s.moveTo(-.008, .004); s.lineTo(.07, 0); s.quadraticCurveTo(.098, .012, .096, .06); s.quadraticCurveTo(.09, .074, .074, .066); s.lineTo(-.006, .03); s.closePath();
  const iron = heads.iron = new T.Group(); add(iron, new T.ExtrudeGeometry(s, { depth: .01, bevelSize: .003, bevelThickness: .003, bevelSegments: 2 }), metal, 0, 0, -.004, -.35); add(iron, new T.CylinderGeometry(.008, .011, .06, 10), metal, 0, .04, .006); for (let i = 0; i < 4; i++) add(iron, new T.BoxGeometry(.05, .002, .001), dark, .05, .014 + i * .01, -.0115 + i * .0035, -.35);
  const putter = heads.putter = new T.Group(); add(putter, new T.BoxGeometry(.12, .032, .022), metal, .035, .018, 0); add(putter, new T.BoxGeometry(.05, .014, .045), dark, .035, .011, .03); add(putter, new T.BoxGeometry(.006, .002, .05), lam('#fff'), .035, .035, .012);
  stick.add(wood, iron, putter);
}
let now, main; // now：今動かしている体。main：打つ人の体
function dress(l) { main = BODY[l.body] ?? BODY.boy; wear(l, main, man, figure); use(main); }
// 相手と同じ体しか無いときは、2人目を出さない
function dressPeer(l) { const B = BODY[l.body] ?? BODY.boy; peer.on = B !== main; if (peer.on) wear(l, B, peer, peerFig); peer.body = B; peer.key = keyOf(l); }
function wear(l, B, g, fig) { B.visor.color.set(l.hat ?? '#ffffff'); B.tint.value[1].set(l.shirt); B.tint.value[2].set(l.hair ?? '#6b4630'); B.tint.wear.value.w = WEAR[keyOf(l)] ?? 0; { const c = B.tint.value[1]; B.tint.trim.value.set(min(c.r, c.g, c.b) > .5 ? '#34506e' : '#f6f4ee'); } /* 白っぽいシャツの柄は紺 */ g.scale.setScalar(l.size); fig.add(B.all); for (const o of Object.values(BODY)) if (o.all.parent === fig) o.all.visible = o === B; }
const WEAR = { boy: 0, girl: 0, himuro: 1, amano: 2, kurose: 3, chichi: 4, shota: 5 }; // シャツの柄：胸の帯・斜めの帯・横じま・濃い肩・ひし形・すその切り替え
const keyOf = l => (l.body ?? 'boy').replace('_f', '').replace(/^(papa|mama)$/, 'chichi'); // 2代目からの親も、動きは父と同じ
function use(B) { now = B; JOINT = B.J; REST = B.REST; bone = B.bone; LEG = JOINT.pel.y - JOINT.anL.y; ARM = REST.armL[0] + REST.foreL[0] + REST.handL[0]; }
function hold(c) { const g = groupOf(c); heads.wood.visible = !g; heads.iron.visible = g === 1; heads.putter.visible = c === PUTT; }

/* ---------- 骨を置く ---------- */
const turnQ = (yaw, lean, side = 0) => quat().setFromAxisAngle(Z1, -lean).multiply(quat().setFromAxisAngle(v(1), side)).multiply(quat().setFromAxisAngle(Y1, yaw));
function aimBone(n, at, to, pole) { const b = bone[n]; b.position.copy(at); b.quaternion.setFromRotationMatrix(basis(to.clone().sub(at), pole).multiply(REST[n][1])); }
// 付け根と先を決めて、間の関節を曲げる
function bend(a, b, from, to, pole, extra = 0) {
  const la = REST[a][0], lb = REST[b][0] + extra, d = to.clone().sub(from), D = clamp(d.length(), .08, (la + lb) * .998); d.normalize();
  const q = (la * la + D * D - lb * lb) / (2 * D), p = pole.clone().addScaledVector(d, -pole.dot(d)).normalize(), mid = from.clone().addScaledVector(d, q).addScaledVector(p, sqrt(max(0, la * la - q * q))), end = from.clone().addScaledVector(d, D);
  return [mid, end];
}
const off = (a, b) => JOINT[a].clone().sub(JOINT[b]);
function trunk(H, hipYaw, hipLean, yaw, lean, side = 0) {
  const qp = turnQ(hipYaw, hipLean), qc = turnQ(yaw, lean, side), C = H.clone().add(off('chest', 'pel').applyQuaternion(quat().slerpQuaternions(qp, qc, .5)));
  bone.pelvis.position.copy(H); bone.pelvis.quaternion.copy(qp); bone.chest.position.copy(C); bone.chest.quaternion.copy(qc); bone.head.position.copy(C).add(off('head', 'chest').applyQuaternion(qc));
  return { qp, sh: s => C.clone().add(off('sh' + s, 'chest').applyQuaternion(qc)), mid: C.clone().add(v(0, .16, 0).applyQuaternion(qc)), dir: (x, y, z) => v(x, y, z).applyQuaternion(qc) };
}
function legs(H, qp, x, wide, heel = 0, lift = 0) { // heel：右のかかと、lift：左のかかと
  for (const [s, k] of [['L', -1], ['R', 1]]) {
    const u = s === 'R' ? heel : lift, out = k * .16 - (s === 'R' ? u * 1.35 : heel * .45 - u * .5), hipF = v(1).applyQuaternion(qp), an = v(x + u * .05, JOINT.anL.y + u * .11, k * wide - u * .05), hip = H.clone().add(off('hi' + s, 'pel').applyQuaternion(qp)), fwd = v(cos(out), 0, sin(out));
    const [kn, end] = bend('thigh' + s, 'shin' + s, hip, an, fwd.clone().add(v(0, 0, k * .12))); aimBone('thigh' + s, hip, kn, fwd.clone().add(hipF)); aimBone('shin' + s, kn, end, fwd);
    bone['foot' + s].position.copy(end); bone['foot' + s].quaternion.setFromAxisAngle(Y1, -out).multiply(quat().setFromAxisAngle(Z1, -u * .95));
  }
}
function armTo(s, sh, hand, pole, grip) { // 手のひらの真ん中を hand へ
  const [el, wr] = bend('arm' + s, 'fore' + s, sh, hand, pole, REST['hand' + s][0]), d = wr.clone().sub(el).normalize(), w = wr.clone().addScaledVector(d, -REST['hand' + s][0]); const front = pole.clone().normalize().negate(); aimBone('arm' + s, sh, el, front); aimBone('fore' + s, el, w, front.clone().add(grip.clone().normalize())); aimBone('hand' + s, w, wr, grip);
}
const mixV = (a, b, t) => a.clone().lerp(b, t);
const hipY = putt => JOINT.anL.y + LEG * (putt ? .9 : .87);
// 振り方の癖。turn：肩の回し、cock：クラブの倒し、sway：腰の寄せ、knee：左のかかとの浮き、wide：足幅の足し、back：上げる秒、stop：上での間、wag：構えの揺すり [回数, 大きさ]
const EVEN = { turn: 1, cock: 1.36, sway: .035, knee: 0, wide: 0, back: .5, stop: .08, wag: [0, 0] }, HABIT = {
  chichi: { ...EVEN, turn: .85, cock: 1.16, wide: .03, back: .85, stop: .16, wag: [1, .1] }, // ゆっくり、小さくまとめる
  shota: { ...EVEN, turn: 1.12, cock: 1.62, sway: .1, knee: .75, back: .34, stop: 0, wag: [4, .2] }, // せわしなく、思い切り
  himuro: { ...EVEN, turn: 1, cock: 1.28, sway: .01, back: .55, stop: .3 }, // 揺すらず、上でぴたりと止まる
  kurose: { ...EVEN, turn: 1.15, cock: 1.5, sway: .06, knee: .35, wide: .06, back: .62, stop: .05, wag: [2, .16] }, // 広く構えて、力で
  amano: { ...EVEN, turn: 1.08, cock: 1.42, sway: .05, knee: .5, back: .46, stop: .02, wag: [3, .12] }, // 弾むように
};
// 構えと振り。th は正で後ろ、負で振り抜き。idle は構えているあいだの時計、gaze は旗を見る度合い
function pose(th, putt = false, idle = 0, gaze = 0, S = EVEN) {
  stick.visible = true; now.all.position.y = now.all.rotation.y = 0; const h = putt ? th : th > 0 ? th * .66 : th * .72, c = putt ? th : th * (th > 0 ? S.cock : 1.36), back = clamp(h / 2.2, 0, 1), thru = putt ? 0 : clamp(-h / 2.4, 0, 1), br = sin(idle * 2) * .004;
  const lean = (putt ? .66 : .56) - thru * .5, H = v(-1.0 + thru * .06, hipY(putt) + thru * .05 + br * .5, back * S.sway - thru * .13), set = () => trunk(H, putt ? 0 : h > 0 ? -h * .3 : -h * .62, lean * .55, putt ? -h * .35 : h > 0 ? -h * .66 * S.turn : -h * .7, lean - br, thru * .1), t = set();
  legs(H, t.qp, -.97, (putt ? .13 : .19) + S.wide, thru, back * S.knee);
  const P0 = now.P[+putt] ??= (() => { const u = trunk(v(-1.0, hipY(putt), 0), 0, (putt ? .66 : .56) * .55, 0, putt ? .66 : .56); return u.mid; })(); set();
  const d = P0.clone().multiplyScalar(-1 / P0.length()), on = a => d.clone().multiplyScalar(cos(a)).addScaledVector(Z1, sin(a)), grip = mixV(P0, t.mid, .8).addScaledVector(on(h), ARM * .84), cd = on(c), sL = t.sh('L'), sR = t.sh('R');
  for (let i = 0; i < 4; i++) for (const [s, k] of [[sL, 0], [sR, .07]]) { const p = grip.clone().addScaledVector(cd, k), q = p.sub(s), l = q.length(); if (l > ARM * .97) grip.addScaledVector(q, ARM * .97 / l - 1); } // 届く所に手を寄せる
  const down = t.dir(-.35, -1, 0); armTo('L', sL, grip, mixV(down, t.dir(0, -.4, -1), .5), cd); armTo('R', sR, grip.clone().addScaledVector(cd, .07), mixV(down, t.dir(-.3, -1, .8), .6), cd);
  stick.position.copy(grip); stick.quaternion.setFromRotationMatrix(new T.Matrix4().makeBasis(cd.clone().negate().cross(Z1.clone().multiplyScalar(cos(c)).addScaledVector(d, -sin(c))).normalize(), cd.clone().negate(), Z1.clone().multiplyScalar(cos(c)).addScaledVector(d, -sin(c)))); // 打つ面は、いつも振る向き
  const L = P0.length() - ARM * .84; shaft.scale.y = L - .02; shaft.position.y = -(L - .02) / 2; for (const o of Object.values(heads)) o.position.y = -L;
  const watch = smooth(.35, .85, thru), yaw = lerp(clamp(-h * .12, -.2, .2) + gaze * 1.15, 1.45, watch), nod = lerp(lerp(.8, .1, gaze), -.05, watch); bone.head.quaternion.setFromAxisAngle(Y1, yaw).multiply(quat().setFromAxisAngle(Z1, -nod));
  face(idle % 3.7 > 3.58 ? 'shut' : 'set');
}
/* ---------- 打っていないときの動き。前（+x）がカメラを向く ---------- */
// 手は [前, 上, 外] を肩から（at: 'head' は頭から）。hop：跳ねる高さ、sink：腰を落とす、spin：体ごと回る
const LOW = [.05, -.57, .06], bump = (t, a, b) => sin(PI * clamp((t - a) / (b - a), 0, 1)), ACTS = {
  jump: t => ({ hop: t < 1.6 ? abs(sin(t * 6.2)) * .13 : 0, yaw: sin(t * 6.2) * .14, lean: -.08, L: [.14, .43 + sin(t * 12.4) * .03, .13], R: [.14, .43 + sin(t * 12.4) * .03, .13], nod: -.12, face: 'joy' }),
  fist: t => { const k = bump(t, .1, .5) + bump(t, .55, .95); return { sink: .03 + k * .03, lean: .1 - k * .06, yaw: -.12 + k * .2, R: [.3 - k * .04, -.2 + k * .3, .05], L: [.12, -.42, .14], pole: [-.3, -1, .3], nod: .1 - k * .16, face: 'joy' }; }, // 片手を2度、引き上げる
  roar: t => { const k = smooth(.12, .35, t), s = sin(t * 38) * .006 * (t < 1.4 ? 1 : 0); return { sink: .07 * k, lean: .12 - k * .26, wide: .1 * k, L: [.26, -.1 - k * .13 + s, .13], R: [.26, -.1 - k * .13 - s, .13], nod: .1 - k * .38, face: 'joy' }; }, // 両手を握って、のけぞる
  spin: t => { const k = smooth(.05, .75, t), up = smooth(.6, .9, t); return { hop: bump(t, .1, .62) * .2, spin: k * PI * 2, lean: -.04, R: [.12, lerp(-.1, .44, up), .1 + sin(t * 11) * .09 * up], L: [.12, lerp(-.1, -.3, up), lerp(.3, .2, up)], nod: -.08, yaw: up * .15, face: 'joy' }; }, // 1回転して、手を振る
  wave: t => ({ yaw: .12, R: [.12, .4, .2 + sin(t * 8) * .12], L: [.08, -.5, .12], nod: -.04, face: 'joy' }),
  cap: t => { const k = smooth(0, .3, t) * (1 - smooth(1.1, 1.5, t)); return { at: 'R', lean: k * .12, R: k > .02 ? [.17, lerp(-.5, .2, k), .06] : LOW, nod: k * .3, face: 'set' }; }, // 帽子のつばに手をそえる
  clap: t => { const g = .035 + .13 * abs(sin(t * 9)); return { lean: .04, L: [.33, .0, g - .147], R: [.33, .03, g - .147], pole: [-.2, -1, .8], nod: .02, face: 'joy' }; },
  droop: t => ({ sink: .015, hip: .06, lean: .3, L: [.1, -.57, .06], R: [.1, -.57, .06], turn: sin(t * 1.8) * .16, nod: .2, face: 'sad' }),
  sky: t => ({ lean: -.13, hip: -.03, L: [.02, -.57, .12], R: [.02, -.57, .12], nod: -.42, turn: sin(t * 1.1) * .08, face: 'shut' }), // 空を仰ぐ
  hold: t => ({ sink: .03, lean: .05 + sin(t * 2.2) * .03, at: 'LR', L: [.02, .2, .13], R: [.02, .2, .13], pole: [-.1, -.6, 1], nod: .05, turn: sin(t * 2.2) * .12, face: 'sad' }), // 頭をかかえる
  knees: t => ({ sink: .09, hip: .5, lean: .8, L: [.2, -.44, -.05], R: [.2, -.44, -.05], pole: [-.2, 0, 1], nod: .5 - smooth(1.3, 1.8, t) * .5, turn: sin(t * 1.5) * .06, face: 'sad' }), // ひざに手をついて、うなだれる
  hips: t => ({ lean: -.02, L: [-.02, -.37, .06], R: [-.02, -.37, .06], pole: [-.5, 0, 1], nod: .12, turn: sin(t * 3.4) * .3 * (1 - smooth(1.2, 1.9, t)), face: 'set' }), // 腰に手をあて、首を振る
  watch: t => ({ lean: .02 + sin(t * 1.6) * .006, hip: 0, L: [.05, -.56, .09], R: [.05, -.56, .09], nod: .16, face: t % 3.4 > 3.28 ? 'shut' : 'set' }),
};
// 人ごとの出し方。[勝負を決めた・ホールインワン, バーディー以上, パー, ボギー, それより悪い]
const MOOD = {
  boy: ['spin', ['jump', 'roar'], ['fist', 'wave'], ['droop', 'sky'], 'hold'], girl: ['spin', ['jump', 'spin'], ['wave', 'fist'], ['droop', 'sky'], 'knees'], chichi: ['roar', 'fist', 'cap', 'hips', 'sky'], shota: ['spin', 'jump', 'jump', 'hold', 'knees'],
  himuro: ['roar', 'fist', 'cap', 'sky', 'hips'], kurose: ['roar', 'roar', 'fist', 'hips', 'hold'], amano: ['spin', 'spin', 'wave', 'knees', 'droop'],
};
const moodOf = (who, rank, i) => { const m = MOOD[who][rank]; return Array.isArray(m) ? m[i % m.length] : m; };
const V3 = (a, k) => v(a[0], a[1], a[2] * k);
function react(kind, t) {
  if (now === main) stick.visible = false; const o = ACTS[kind](t), u = kind === 'watch' ? 1 : smooth(0, .3, t), hop = (o.hop ?? 0) * u, z = now.J.pel.y / .904, H = v(-(o.sink ?? 0) * .35 * u, JOINT.pel.y - (.015 + (o.sink ?? 0) * u) * z, 0), b = trunk(H, 0, (o.hip ?? 0) * u, (o.yaw ?? 0) * u, (o.lean ?? 0) * u);
  legs(H, b.qp, 0, .13 + (o.wide ?? 0) * u, 0); now.all.position.y = hop; now.all.rotation.y = o.spin ?? 0;
  const head = quat().setFromAxisAngle(Y1, (o.turn ?? 0) * u).multiply(quat().setFromAxisAngle(Z1, -(o.nod ?? 0) * u));
  for (const [s, k] of [['L', -1], ['R', 1]]) {
    const sh = b.sh(s), low = sh.clone().add(V3(LOW, k)), to = (o.at?.includes(s) ? bone.head.position.clone().add(V3(o[s], k).applyQuaternion(head)) : sh.clone().add(V3(o[s] ?? LOW, k).multiplyScalar(ARM / .6))), up = to.y > sh.y - .15, pole = o.pole ? V3(o.pole, k) : up ? v(.1, -.3, k) : v(-1, 0, k * .4);
    armTo(s, sh, mixV(low, to, u), pole, v(1, .01, 0));
  }
  bone.head.quaternion.copy(head); face(o.face);
}
// 2人目を動かす。骨の行き先を入れ替えて、終わったら戻す
function movePeer(kind, t) { use(peer.body); react(kind, t); use(main); }
dress({ size: 1, shirt: '#1f5fbf', hat: '#ffffff' }); pose(0);
