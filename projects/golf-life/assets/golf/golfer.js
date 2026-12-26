'use strict';
// 打つ人。形は man_名前.js（tool/golf/vrm.py が作る）、ここは骨の動かし方。体の中の向き：前が +x、旗の側（左手）が -z
const man = new T.Group(), figure = new T.Group(); scene.add(man); man.add(figure); figure.scale.setScalar(1.1);
const v = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), quat = () => new T.Quaternion();
let JOINT, REST, bone, LEG, ARM; // dress が男女どちらかの体に差し替える
const Y1 = v(0, 1, 0), Z1 = v(0, 0, 1), basis = (d, p) => { const y = d.clone().normalize(), x = p.clone().addScaledVector(y, -p.dot(y)).normalize(); return new T.Matrix4().makeBasis(x, y, x.clone().cross(y)); };

/* ---------- 体。男女とも、絵1枚・布と肌1回・顔の上に重ねるもの1回で描く ---------- */
const tint = { value: [new T.Color('#fff'), new T.Color(), new T.Color(), new T.Color('#f4f6f8')] }; // 絵のまま、シャツ、髪、手袋
const skinMat = (map, over) => { const m = new T.MeshLambertMaterial(over ? { map, transparent: true, depthWrite: false, side: T.DoubleSide } : { map, alphaTest: .5, side: T.DoubleSide }); m.onBeforeCompile = s => {
  s.uniforms.tint = tint; s.uniforms.sunDir = sunDir; s.vertexShader = 'attribute float part; flat varying float vPart;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvPart = part;');
  s.fragmentShader = 'uniform vec3 tint[4], sunDir; flat varying float vPart;\n' + s.fragmentShader.replace('#include <map_fragment>', '#include <map_fragment>\nint K = int(vPart + .5); if (K == 3) diffuseColor.rgb = vec3(dot(diffuseColor.rgb, vec3(.35))); diffuseColor.rgb *= tint[K];')
    .replace('#include <opaque_fragment>', `vec3 E = normalize(vViewPosition), Lv = normalize((viewMatrix * vec4(sunDir, 0.)).xyz), Hv = normalize(E + Lv); float ndl = dot(normal, Lv), rim = pow(1. - max(dot(E, normal), 0.), 3.);
    outgoingLight = mix(outgoingLight, diffuseColor.rgb * (K == 0 ? vec3(1.02, .80, .74) : vec3(.80, .82, .92)), K == 0 ? .46 : .24); // 影の側を、暗くしすぎず暖かく
    outgoingLight += diffuseColor.rgb * rim * vec3(.34, .40, .48);
    if (K == 0) outgoingLight += diffuseColor.rgb * vec3(.20, .07, .04) * smoothstep(-.5, .1, ndl) * smoothstep(.6, .05, ndl);
    else if (K == 2) { vec3 up = normalize((viewMatrix * vec4(0., 1., 0., 0.)).xyz), tg = normalize(up - normal * dot(up, normal) + 1e-4); float th = dot(tg, Hv); outgoingLight += (diffuseColor.rgb * 1.5 + .04) * pow(sqrt(max(0., 1. - th * th)), 60.) * smoothstep(0., .5, ndl) * .6; }\n#include <opaque_fragment>`);
}; m.customProgramCacheKey = () => 'man' + !!over; return m; };
const visor = lam('#ffffff', { side: T.DoubleSide });
function body(d) {
  const J = Object.fromEntries(Object.entries(d.joints).map(([k, p]) => [k, v(...p)])), bone = {}, all = new T.Group(), skel = MAN.bones.map(([n, a]) => { const b = new T.Bone(); b.position.copy(J[a]); all.add(b); return bone[n] = b; }); figure.add(all);
  const skeleton = new T.Skeleton(skel, MAN.bones.map(([, a]) => new T.Matrix4().makeTranslation(...J[a].clone().negate().toArray()))), F = s => Float32Array.from(bytes(s, Int16Array), a => a / 16000), at = (a, n, k) => new T.BufferAttribute(a, n, k);
  const nr = bytes(d.nr, Int8Array), N = new Int8Array(d.n * 3), part = new Float32Array(d.n); for (let i = 0; i < d.n; i++) { N.set(nr.subarray(i * 4, i * 4 + 3), i * 3); part[i] = nr[i * 4 + 3]; }
  const base = { position: at(F(d.p), 3), normal: at(N, 3, true), uv: at(bytes(d.uv, Uint16Array), 2, true), part: at(part, 1), skinIndex: at(bytes(d.j, Uint8Array), 4), skinWeight: at(bytes(d.w, Uint8Array), 4, true) }, morph = Object.values(d.morph).map(s => { const a = new Float32Array(d.n * 3); a.set(F(s)); return at(a, 3); });
  const map = new T.Texture(); map.colorSpace = T.SRGBColorSpace; map.flipY = false; map.anisotropy = 8; const im = new Image(), painted = new Promise(ok => { im.onload = () => { map.image = im; map.needsUpdate = true; ok(); }; im.onerror = ok; }); im.src = d.map;
  const meshes = ['solid', 'over'].map(k => { const g = new T.BufferGeometry(); for (const a in base) g.setAttribute(a, base[a]); g.morphAttributes.position = morph; g.morphTargetsRelative = true; g.setIndex(at(bytes(d[k], Uint16Array), 1)); const m = new T.SkinnedMesh(g, skinMat(map, k === 'over')); m.bind(skeleton, new T.Matrix4()); m.frustumCulled = false; m.castShadow = k === 'solid'; m.renderOrder = k === 'over' ? 2 : 0; all.add(m); return m; });
  { // サンバイザー。髪の外まわりを測って、それに沿わせる
    const P = base.position.array, H = J.head, big = (J.top.y - H.y) / .325, y0 = H.y + .25 * big, M = 72, raw = Array.from({ length: M }, () => []); for (let i = 0; i < d.n; i++) if (part[i] === 2 && abs(P[i * 3 + 1] - y0) < .03 * big) { const x = P[i * 3] - H.x, z = P[i * 3 + 2]; raw[floor((atan2(z, x) / PI + 1) / 2 * M) % M].push(hypot(x, z)); }
    const r = raw.map((_, i) => { const a = []; for (let k = -2; k <= 2; k++) a.push(...raw[(i + k + M) % M]); a.sort((p, q) => p - q); return a[floor(a.length * .97)] ?? .16 * big; }), R = i => { let s = 0; for (let k = -5; k <= 5; k++) s += r[(i + k + M * 2) % M]; return s / 11 + .012; };
    const pts = [], ix = [], row = f => { for (let i = 0; i <= M; i++) { const q = (i / M * 2 - 1) * PI, [e, y] = f(q), k = R(i % M) + e * big; pts.push(cos(q) * k, y0 - H.y + (cos(q) * .02 + y) * big, sin(q) * k); } }, front = q => max(0, cos(q * .92)) ** .7 * (abs(q) < 1.7 ? 1 : 0);
    row(() => [-.004, .03]); row(() => [.004, .024]); row(() => [.006, -.02]); row(q => [.006 + front(q) * .06, -.026 - front(q) * .01]); row(q => [.006 + front(q) * .11, -.034 - front(q) * .028]); row(q => [front(q) * .105, -.04 - front(q) * .028]); row(() => [-.004, -.03]);
    for (let j = 0; j < 6; j++) for (let i = 0; i < M; i++) { const a = j * (M + 1) + i, b = a + M + 1; ix.push(a, a + 1, b, b, a + 1, b + 1); }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pts, 3)); g.setIndex(ix); g.computeVertexNormals(); const cap = new T.Mesh(g, visor); cap.castShadow = true; bone.head.add(cap);
  }
  const REST = {}; for (const [n, a, b] of MAN.bones) REST[n] = [J[a].distanceTo(J[b]), basis(J[b].clone().sub(J[a]), v(1)).invert()];
  return { J, bone, REST, all, meshes, painted };
}
const BODY = { boy: body(MAN.boy) }, FACES = Object.keys(MAN.boy.morph);
// その大会に出る人の体だけを読み込む。読めないときは boy で進める
const fetchBody = n => BODY[n] ? BODY[n].painted : new Promise(ok => { const s = document.createElement('script'); s.src = `man_${n}.js`; s.onload = () => { BODY[n] ??= body(MAN[n]); delete MAN[n]; ok(BODY[n].painted); }; s.onerror = ok; document.head.append(s); });
const face = k => { for (const m of BODY[man.who].meshes) FACES.forEach((n, i) => m.morphTargetInfluences[i] = +(n === k)); };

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
function dress(l) { visor.color.set(l.hat ?? '#ffffff'); tint.value[1].set(l.shirt); tint.value[2].set(l.hair ?? '#6b4630'); man.scale.setScalar(l.size); man.who = BODY[l.body] ? l.body : 'boy'; const B = BODY[man.who]; for (const o of Object.values(BODY)) o.all.visible = o === B; JOINT = B.J; REST = B.REST; bone = B.bone; LEG = JOINT.pel.y - JOINT.anL.y; ARM = REST.armL[0] + REST.foreL[0] + REST.handL[0]; pose.P = []; }
function hold(c) { heads.wood.visible = c < 2; heads.iron.visible = c >= 2 && c !== PUTT; heads.putter.visible = c === PUTT; }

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
function legs(H, qp, x, wide, heel = 0) {
  for (const [s, k] of [['L', -1], ['R', 1]]) {
    const u = s === 'R' ? heel : 0, out = k * .16 - (s === 'R' ? u * 1.35 : heel * .45), hipF = v(1).applyQuaternion(qp), an = v(x + u * .05, JOINT.anL.y + u * .11, k * wide - u * .05), hip = H.clone().add(off('hi' + s, 'pel').applyQuaternion(qp)), fwd = v(cos(out), 0, sin(out));
    const [kn, end] = bend('thigh' + s, 'shin' + s, hip, an, fwd.clone().add(v(0, 0, k * .12))); aimBone('thigh' + s, hip, kn, fwd.clone().add(hipF)); aimBone('shin' + s, kn, end, fwd);
    bone['foot' + s].position.copy(end); bone['foot' + s].quaternion.setFromAxisAngle(Y1, -out).multiply(quat().setFromAxisAngle(Z1, -u * .95));
  }
}
function armTo(s, sh, hand, pole, grip) { // 手のひらの真ん中を hand へ
  const [el, wr] = bend('arm' + s, 'fore' + s, sh, hand, pole, REST['hand' + s][0]), d = wr.clone().sub(el).normalize(), w = wr.clone().addScaledVector(d, -REST['hand' + s][0]); const front = pole.clone().normalize().negate(); aimBone('arm' + s, sh, el, front); aimBone('fore' + s, el, w, front.clone().add(grip.clone().normalize())); aimBone('hand' + s, w, wr, grip);
}
const mixV = (a, b, t) => a.clone().lerp(b, t);
const hipY = putt => JOINT.anL.y + LEG * (putt ? .9 : .87);
// 構えと振り。th は正で後ろ、負で振り抜き。idle は構えているあいだの時計、gaze は旗を見る度合い
function pose(th, putt = false, idle = 0, gaze = 0) {
  stick.visible = true; const h = putt ? th : th > 0 ? th * .66 : th * .72, c = putt ? th : th * 1.36, back = clamp(h / 2.2, 0, 1), thru = putt ? 0 : clamp(-h / 2.4, 0, 1), br = sin(idle * 2) * .004;
  const lean = (putt ? .66 : .56) - thru * .5, H = v(-1.0 + thru * .06, hipY(putt) + thru * .05 + br * .5, back * .035 - thru * .13), t = trunk(H, putt ? 0 : h > 0 ? -h * .3 : -h * .62, lean * .55, putt ? -h * .35 : h > 0 ? -h * .66 : -h * .7, lean - br, thru * .1);
  legs(H, t.qp, -.97, putt ? .13 : .19, thru);
  const P0 = pose.P[+putt] ??= (() => { const u = trunk(v(-1.0, hipY(putt), 0), 0, (putt ? .66 : .56) * .55, 0, putt ? .66 : .56); return u.mid; })(); if (pose.first !== putt) { pose.first = putt; trunk(H, putt ? 0 : h > 0 ? -h * .3 : -h * .62, lean * .55, putt ? -h * .35 : h > 0 ? -h * .66 : -h * .7, lean - br, thru * .1); }
  const d = P0.clone().multiplyScalar(-1 / P0.length()), on = a => d.clone().multiplyScalar(cos(a)).addScaledVector(Z1, sin(a)), grip = mixV(P0, t.mid, .8).addScaledVector(on(h), ARM * .84), cd = on(c), sL = t.sh('L'), sR = t.sh('R');
  for (let i = 0; i < 4; i++) for (const [s, k] of [[sL, 0], [sR, .07]]) { const p = grip.clone().addScaledVector(cd, k), q = p.sub(s), l = q.length(); if (l > ARM * .97) grip.addScaledVector(q, ARM * .97 / l - 1); } // 届く所に手を寄せる
  const down = t.dir(-.35, -1, 0); armTo('L', sL, grip, mixV(down, t.dir(0, -.4, -1), .5), cd); armTo('R', sR, grip.clone().addScaledVector(cd, .07), mixV(down, t.dir(-.3, -1, .8), .6), cd);
  stick.position.copy(grip); stick.quaternion.setFromRotationMatrix(new T.Matrix4().makeBasis(cd.clone().negate().cross(Z1.clone().multiplyScalar(cos(c)).addScaledVector(d, -sin(c))).normalize(), cd.clone().negate(), Z1.clone().multiplyScalar(cos(c)).addScaledVector(d, -sin(c)))); // 打つ面は、いつも振る向き
  const L = P0.length() - ARM * .84; shaft.scale.y = L - .02; shaft.position.y = -(L - .02) / 2; for (const o of Object.values(heads)) o.position.y = -L;
  const watch = smooth(.35, .85, thru), yaw = lerp(clamp(-h * .12, -.2, .2) + gaze * 1.15, 1.45, watch), nod = lerp(lerp(.8, .1, gaze), -.05, watch); bone.head.quaternion.setFromAxisAngle(Y1, yaw).multiply(quat().setFromAxisAngle(Z1, -nod));
  face(idle % 3.7 > 3.58 ? 'shut' : 'set');
}
pose.P = [];
// 上がったあと。前（+x）がカメラを向く。good で跳ねて喜び、そうでなければ肩を落とす
function react(good, t) {
  stick.visible = false; const u = smooth(0, .35, t), hop = good ? abs(sin(t * 6.2)) * .13 * (t < 1.6 ? 1 : 0) * u : 0, sag = good ? 0 : u, H = v(0, JOINT.pel.y - .015 + hop - sag * .015 - (good ? .03 * u : 0), 0), b = trunk(H, 0, sag * .06, good ? sin(t * 6.2) * .14 * u : 0, good ? -.08 * u : sag * .3); legs(H.clone().setY(H.y - hop), b.qp, .0, .13);
  if (hop) for (const s of ['L', 'R']) for (const n of ['thigh', 'shin', 'foot']) bone[n + s].position.y += hop;
  for (const [s, k] of [['L', -1], ['R', 1]]) { const sh = b.sh(s), low = sh.clone().add(v(.05 + sag * .05, -ARM * .96, k * .1)), high = sh.clone().add(good ? v(.14, ARM * .72 + sin(t * 12.4) * .03, k * .3) : low.clone().sub(sh)), p = mixV(low, high, u); armTo(s, sh, p, good ? v(.1, -.3, k) : v(-1, 0, k * .4), v(1)); }
  bone.head.quaternion.setFromAxisAngle(Y1, good ? 0 : sin(t * 1.8) * .16 * u).multiply(quat().setFromAxisAngle(Z1, good ? .12 * u : -.2 * u)); face(good ? 'joy' : 'sad');
}
dress({ size: 1, shirt: '#1f5fbf', hat: '#ffffff' }); pose(0);
