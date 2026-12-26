'use strict';
// 打つ人。形は man.js（tool/golf/man.js が作る）、ここは骨の動かし方。体の中の向き：前が +x、旗の側（左手）が -z
const man = new T.Group(), figure = new T.Group(); scene.add(man); man.add(figure); figure.scale.setScalar(1.1);
const v = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), quat = () => new T.Quaternion();
const JOINT = Object.fromEntries(Object.entries(MAN.joints).map(([k, p]) => [k, v(...p)])), bone = {}, skel = [];
for (const [n, a] of MAN.bones) { const b = new T.Bone(); b.position.copy(JOINT[a]); figure.add(b); bone[n] = b; skel.push(b); }
figure.updateMatrixWorld(true);
const skeleton = new T.Skeleton(skel, skel.map((b, i) => new T.Matrix4().makeTranslation(...JOINT[MAN.bones[i][1]].clone().negate().toArray())));

/* ---------- 顔。描いた目と口を、頭の前から貼る ---------- */
const faces = {};
function drawFace(kind) {
  const [c, g] = paper(512, 512), X = z => (z + .2) / .4 * 512, Y = y => (1.86 - y) / .46 * 512, S = 512 / .4; g.lineCap = g.lineJoin = 'round';
  for (const s of [-1, 1]) {
    const x = X(.076 * s), y = Y(1.583), cheek = g.createRadialGradient(X(.112 * s), Y(1.527), 0, X(.112 * s), Y(1.527), .036 * S); cheek.addColorStop(0, 'rgba(240,110,90,.42)'); cheek.addColorStop(1, 'rgba(240,110,90,0)'); g.fillStyle = cheek; g.fillRect(0, 0, 512, 512);
    g.strokeStyle = '#3a2418'; g.lineWidth = 8; g.beginPath();
    if (kind[0] === 'joy') { g.moveTo(x - 27, y + 12); g.quadraticCurveTo(x, y - 30, x + 27, y + 12); g.stroke(); }
    else if (kind[0] === 'shut') { g.moveTo(x - 25, y + 6); g.quadraticCurveTo(x, y + 20, x + 25, y + 6); g.stroke(); }
    else {
      const h = kind[0] === 'sad' ? 25 : 36; g.save(); g.beginPath(); g.ellipse(x, y, 25, h, 0, 0, 7); g.fillStyle = '#fff'; g.fill(); g.clip();
      const e = g.createLinearGradient(0, y - 30, 0, y + 34); e.addColorStop(0, '#2a1710'); e.addColorStop(.55, '#5a3420'); e.addColorStop(1, '#a86a3c'); g.fillStyle = e; g.beginPath(); g.ellipse(x - s * 2, y + 3, 20, 31, 0, 0, 7); g.fill(); g.fillStyle = '#1b0f0a'; g.beginPath(); g.ellipse(x - s * 2, y + 1, 10, 16, 0, 0, 7); g.fill();
      g.fillStyle = '#fff'; g.beginPath(); g.ellipse(x - 8, y - 11, 7, 9, 0, 0, 7); g.fill(); g.globalAlpha = .7; g.beginPath(); g.ellipse(x + 7, y + 16, 4, 5, 0, 0, 7); g.fill(); g.restore();
      g.lineWidth = 9; g.beginPath(); g.moveTo(x - 27, y - h * .45); g.quadraticCurveTo(x, y - h * 1.42, x + 27, y - h * .45); if (kind[1]) { g.moveTo(x + s * 25, y - h * .5); g.lineTo(x + s * 37, y - h * .85); } g.stroke();
    }
    const by = Y(1.642), t = { sad: 11, set: -5, joy: 3 }[kind[0]] ?? 0; g.lineWidth = kind[1] ? 7 : 11; g.strokeStyle = '#4a2e1c'; g.beginPath(); g.moveTo(x - s * 23, by - t); g.quadraticCurveTo(x, by - 12, x + s * 27, by + t); g.stroke();
  }
  const x = X(0), y = Y(1.497); g.strokeStyle = '#8a3a2c'; g.lineWidth = 6; g.beginPath();
  if (kind[0] === 'joy') { g.moveTo(x - 38, y - 12); g.quadraticCurveTo(x, y - 4, x + 38, y - 12); g.quadraticCurveTo(x + 28, y + 30, x, y + 30); g.quadraticCurveTo(x - 28, y + 30, x - 38, y - 12); g.fillStyle = '#8c2f2a'; g.fill(); g.save(); g.clip(); g.fillStyle = '#fff'; g.fillRect(x - 40, y - 14, 80, 13); g.fillStyle = '#f08a80'; g.beginPath(); g.ellipse(x, y + 28, 22, 12, 0, 0, 7); g.fill(); g.restore(); }
  else if (kind[0] === 'sad') { g.moveTo(x - 19, y + 6); g.quadraticCurveTo(x, y - 9, x + 19, y + 6); }
  else { g.moveTo(x - 21, y - 3); g.quadraticCurveTo(x, y + 9, x + 21, y - 3); }
  g.stroke(); return tex(c);
}
const faceMap = { value: null }, face = (k, girl) => faceMap.value = faces[k + girl] ??= drawFace([k, girl]);

/* ---------- 肌と服 ---------- */
const SURF = { // 高さ h（しわ・髪の筋・布の目）と、色 col の足し方。vR は動く前の位置
  hair: 'float q = atan(vR.z, vR.x + .02), st = sin(q * 58. + sin(vR.y * 17.) * 1.6) * .6 + sin(q * 131. + vR.y * 23.) * .4; h = 0.; col *= .9 + .17 * st * smoothstep(12., 5., length(vViewPosition));',
  cloth: 'float w = smoothstep(1.16, .98, vR.y) * smoothstep(.86, .95, vR.y); h = .0045 * w * sin(vR.y * 74. + sin(vR.x * 24. + vR.z * 17.) * 1.5) + .003 * sin(vR.y * 41. + abs(vR.z) * 95. + vR.x * 30.) * smoothstep(.06, .2, abs(vR.z)) * step(1., vR.y);',
  pants: 'h = .004 * sin(vR.y * 88. + vR.x * 34. + vR.z * 20.) * (smoothstep(.12, .0, abs(vR.y - .47)) + smoothstep(.09, .0, abs(vR.y - .12)) + smoothstep(.08, .0, abs(vR.y - .82))); if (abs(abs(vR.z) - .1) < .0022 && vR.x > .02 && vR.y < .8) col *= .93;',
  cap: 'float q = abs(sin(atan(vR.z, vR.x + .012) * 3.)) * length(vR.xz + vec2(.012, 0.)); if (vR.y > 1.695) { col *= 1. - .16 * smoothstep(.007, .001, q) * near; } else if (vR.x > .12) { float e = length(vec2((vR.x - .165) / .165, vR.z / .16)); col *= 1. - .13 * near * smoothstep(.012, .0, abs(fract(e * 7.) - .5) / 7.); }',
  skin: '', shoe: 'col *= 1. - .12 * smoothstep(.004, .0, abs(vR.x - .03 - vR.y * .3));',
};
const cloth3 = (color, kind = 'skin', decal) => { const m = lam(color, { vertexColors: true }); m.onBeforeCompile = s => {
  s.uniforms.faceMap = faceMap; s.uniforms.sunDir = sunDir; s.vertexShader = 'varying vec3 vR;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvR = position;');
  s.fragmentShader = 'varying vec3 vR; uniform sampler2D faceMap; uniform vec3 sunDir;\n' + s.fragmentShader.replace('#include <color_fragment>', `float ao = vColor.r; vec3 col = diffuseColor.rgb; float h = 0., near = smoothstep(9., 4., length(vViewPosition)); { ${SURF[kind]} } diffuseColor.rgb = col * ${kind === 'skin' ? 'mix(vec3(.80, .46, .36), vec3(1.), ao)' : 'mix(vec3(.42, .44, .55), vec3(1.), ao)'};
    ${decal ? 'if (vR.x > .03) { vec4 q = texture2D(faceMap, (vR.zy - vec2(-.2, 1.4)) / vec2(.4, .46)); diffuseColor.rgb = mix(diffuseColor.rgb, q.rgb, q.a); }' : ''}`)
    .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>\n{ vec3 px = dFdx(-vViewPosition), py = dFdy(-vViewPosition), r1 = cross(py, normal), r2 = cross(normal, px); float dt = dot(px, r1); normal = normalize(abs(dt) * normal - sign(dt) * (dFdx(h) * r1 + dFdy(h) * r2)); }`)
    .replace('#include <opaque_fragment>', `vec3 E = normalize(vViewPosition), Lv = normalize((viewMatrix * vec4(sunDir, 0.)).xyz), Hv = normalize(E + Lv); float ndl = dot(normal, Lv), rim = pow(1. - max(dot(E, normal), 0.), 3.);
    outgoingLight = outgoingLight * 1.06 + diffuseColor.rgb * rim * vec3(.42, .5, .6);
    ${{ skin: 'outgoingLight += diffuseColor.rgb * vec3(.34, .10, .05) * smoothstep(-.45, .1, ndl) * smoothstep(.55, .05, ndl); outgoingLight += vec3(.10) * pow(max(dot(normal, Hv), 0.), 26.);', hair: 'vec3 tg = normalize((viewMatrix * vec4(.12, 1., 0., 0.)).xyz); tg = normalize(tg - normal * dot(tg, normal) + normal * .09 * sin(atan(vR.z, vR.x + .02) * 58.)); float th = dot(tg, Hv); outgoingLight += (diffuseColor.rgb * 1.6 + .06) * pow(sqrt(max(0., 1. - th * th)), 46.) * smoothstep(-.1, .4, ndl) * .75;', shoe: 'outgoingLight += vec3(.22) * pow(max(dot(normal, Hv), 0.), 40.);' }[kind] ?? 'outgoingLight += diffuseColor.rgb * .10 * pow(max(dot(normal, Hv), 0.), 8.);'}\n#include <opaque_fragment>`);
}; m.customProgramCacheKey = () => 'man' + kind + !!decal; return m; };
const wear = { face: cloth3('#ffd3b0', 'skin', true), skin: cloth3('#ffd3b0'), shirt: cloth3('#1f5fbf', 'cloth'), trim: cloth3('#ffffff', 'shoe'), pants: cloth3('#e9ddc4', 'pants'), skirt: cloth3('#27405f', 'pants'), shoes: cloth3('#f4f6f8', 'shoe'), soles: cloth3('#c9d2d8', 'shoe'), hair: cloth3('#5a3823', 'hair'), cap: cloth3('#ffffff', 'cap') };
const look = { legs: 'skin', glove: 'trim', socks: 'trim', hairB: 'hair', hairG: 'hair', tie: 'shirt' }, part = {};
for (const [n, [N, M, b64]] of Object.entries(MAN.parts)) {
  const raw = atob(b64), u8 = new Uint8Array(raw.length); for (let i = 0; i < raw.length; i++) u8[i] = raw.charCodeAt(i);
  const P = Float32Array.from(new Int16Array(u8.buffer, 0, N * 3), a => a / 16000), Q = new Int8Array(u8.buffer, N * 6, N * 3), ao = u8.subarray(N * 9, N * 10), c = new Uint8Array(N * 3), si = new Uint16Array(N * 4), sw = new Float32Array(N * 4);
  for (let i = 0; i < N; i++) { c.fill(ao[i], i * 3, i * 3 + 3); si[i * 4] = u8[N * 10 + i * 3]; si[i * 4 + 1] = u8[N * 10 + i * 3 + 1]; const k = u8[N * 10 + i * 3 + 2] / 255; sw[i * 4] = k; sw[i * 4 + 1] = 1 - k; }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(P, 3)); g.setAttribute('normal', new T.BufferAttribute(Float32Array.from(Q, a => a / 127), 3)); g.setAttribute('color', new T.BufferAttribute(c, 3, true)); g.setAttribute('skinIndex', new T.BufferAttribute(si, 4)); g.setAttribute('skinWeight', new T.BufferAttribute(sw, 4)); g.setIndex(new T.BufferAttribute(new Uint16Array(u8.buffer.slice(N * 13, N * 13 + M * 2)), 1));
  const m = new T.SkinnedMesh(g, wear[look[n] ?? n]); m.bind(skeleton, new T.Matrix4()); m.frustumCulled = false; m.castShadow = true; figure.add(m); part[n] = m;
}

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
function dress(l) { wear.shirt.color.set(l.shirt); wear.cap.color.set(l.hat); wear.hair.color.set(l.hair ?? '#5a3823'); man.scale.setScalar(l.size); man.girl = !!l.girl; for (const [n, g] of [['pants', false], ['hairB', false], ['skirt', true], ['legs', true], ['socks', true], ['hairG', true], ['tie', true]]) part[n].visible = g === man.girl; }
function hold(c) { heads.wood.visible = c < 2; heads.iron.visible = c >= 2 && c !== PUTT; heads.putter.visible = c === PUTT; }

/* ---------- 骨を置く ---------- */
const Y1 = v(0, 1, 0), Z1 = v(0, 0, 1), turnQ = (yaw, lean, side = 0) => quat().setFromAxisAngle(Z1, -lean).multiply(quat().setFromAxisAngle(v(1), side)).multiply(quat().setFromAxisAngle(Y1, yaw));
const basis = (d, p) => { const y = d.clone().normalize(), x = p.clone().addScaledVector(y, -p.dot(y)).normalize(); return new T.Matrix4().makeBasis(x, y, x.clone().cross(y)); };
const REST = {}; for (const [n, a, b] of MAN.bones) REST[n] = [JOINT[a].distanceTo(JOINT[b]), basis(JOINT[b].clone().sub(JOINT[a]), v(1)).invert()];
function aimBone(n, at, to, pole) { const b = bone[n]; b.position.copy(at); b.quaternion.setFromRotationMatrix(basis(to.clone().sub(at), pole).multiply(REST[n][1])); }
// 付け根と先を決めて、間の関節を曲げる
function bend(a, b, from, to, pole, extra = 0) {
  const la = REST[a][0], lb = REST[b][0] + extra, d = to.clone().sub(from), D = clamp(d.length(), .08, (la + lb) * .998); d.normalize();
  const q = (la * la + D * D - lb * lb) / (2 * D), p = pole.clone().addScaledVector(d, -pole.dot(d)).normalize(), mid = from.clone().addScaledVector(d, q).addScaledVector(p, sqrt(max(0, la * la - q * q))), end = from.clone().addScaledVector(d, D);
  return [mid, end];
}
const off = (a, b) => JOINT[a].clone().sub(JOINT[b]), REACH = .5;
function trunk(H, hipYaw, hipLean, yaw, lean, side = 0) {
  const qp = turnQ(hipYaw, hipLean), qc = turnQ(yaw, lean, side), C = H.clone().add(off('chest', 'pel').applyQuaternion(quat().slerpQuaternions(qp, qc, .5)));
  bone.pelvis.position.copy(H); bone.pelvis.quaternion.copy(qp); bone.chest.position.copy(C); bone.chest.quaternion.copy(qc); bone.head.position.copy(C).add(off('head', 'chest').applyQuaternion(qc));
  return { qp, sh: s => C.clone().add(off('sh' + s, 'chest').applyQuaternion(qc)), mid: C.clone().add(v(0, .16, 0).applyQuaternion(qc)), dir: (x, y, z) => v(x, y, z).applyQuaternion(qc) };
}
function legs(H, qp, x, wide, heel = 0) {
  for (const [s, k] of [['L', -1], ['R', 1]]) {
    const u = s === 'R' ? heel : 0, out = k * .16 - (s === 'R' ? u * 1.35 : heel * .45), hipF = v(1).applyQuaternion(qp), an = v(x + u * .05, .09 + u * .13, k * wide - u * .05), hip = H.clone().add(off('hi' + s, 'pel').applyQuaternion(qp)), fwd = v(cos(out), 0, sin(out));
    const [kn, end] = bend('thigh' + s, 'shin' + s, hip, an, fwd.clone().add(v(0, 0, k * .12))); aimBone('thigh' + s, hip, kn, fwd.clone().add(hipF)); aimBone('shin' + s, kn, end, fwd);
    bone['foot' + s].position.copy(end); bone['foot' + s].quaternion.setFromAxisAngle(Y1, -out).multiply(quat().setFromAxisAngle(Z1, -u * .95));
  }
}
function armTo(s, sh, hand, pole, grip) { // 手のひらの真ん中を hand へ
  const [el, wr] = bend('arm' + s, 'fore' + s, sh, hand, pole, .05), d = wr.clone().sub(el).normalize(), w = wr.clone().addScaledVector(d, -.05); const front = pole.clone().normalize().negate(); aimBone('arm' + s, sh, el, front); aimBone('fore' + s, el, w, front.clone().add(grip.clone().normalize())); aimBone('hand' + s, w, wr, grip);
}
const mixV = (a, b, t) => a.clone().lerp(b, t);
// 構えと振り。th は正で後ろ、負で振り抜き。idle は構えているあいだの時計、gaze は旗を見る度合い
function pose(th, putt = false, idle = 0, gaze = 0) {
  stick.visible = true; const h = putt ? th : th > 0 ? th * .66 : th * .72, c = putt ? th : th * 1.36, back = clamp(h / 2.2, 0, 1), thru = putt ? 0 : clamp(-h / 2.4, 0, 1), br = sin(idle * 2) * .004;
  const lean = (putt ? .66 : .56) - thru * .5, H = v(-1.0 + thru * .06, (putt ? .81 : .795) + thru * .06 + br * .5, back * .035 - thru * .13), t = trunk(H, putt ? 0 : h > 0 ? -h * .3 : -h * .62, lean * .55, putt ? -h * .35 : h > 0 ? -h * .66 : -h * .7, lean - br, thru * .1);
  legs(H, t.qp, -.97, putt ? .13 : .19, thru);
  const P0 = pose.P[+putt] ??= (() => { const u = trunk(v(-1.0, putt ? .81 : .795, 0), 0, (putt ? .66 : .56) * .55, 0, putt ? .66 : .56); return u.mid; })(); if (pose.first !== putt) { pose.first = putt; trunk(H, putt ? 0 : h > 0 ? -h * .3 : -h * .62, lean * .55, putt ? -h * .35 : h > 0 ? -h * .66 : -h * .7, lean - br, thru * .1); }
  const d = P0.clone().multiplyScalar(-1 / P0.length()), on = a => d.clone().multiplyScalar(cos(a)).addScaledVector(Z1, sin(a)), grip = mixV(P0, t.mid, .8).addScaledVector(on(h), REACH), cd = on(c), sL = t.sh('L'), sR = t.sh('R');
  for (let i = 0; i < 4; i++) for (const [s, k] of [[sL, 0], [sR, .07]]) { const p = grip.clone().addScaledVector(cd, k), q = p.sub(s), l = q.length(); if (l > .54) grip.addScaledVector(q, .54 / l - 1); } // 届く所に手を寄せる
  const down = t.dir(-.35, -1, 0); armTo('L', sL, grip, mixV(down, t.dir(0, -.4, -1), .5), cd); armTo('R', sR, grip.clone().addScaledVector(cd, .07), mixV(down, t.dir(-.3, -1, .8), .6), cd);
  stick.position.copy(grip); stick.quaternion.setFromRotationMatrix(new T.Matrix4().makeBasis(cd.clone().negate().cross(Z1.clone().multiplyScalar(cos(c)).addScaledVector(d, -sin(c))).normalize(), cd.clone().negate(), Z1.clone().multiplyScalar(cos(c)).addScaledVector(d, -sin(c)))); // 打つ面は、いつも振る向き
  const L = P0.length() - REACH; shaft.scale.y = L - .02; shaft.position.y = -(L - .02) / 2; for (const o of Object.values(heads)) o.position.y = -L;
  const watch = smooth(.35, .85, thru), yaw = lerp(clamp(-h * .12, -.2, .2) + gaze * 1.15, 1.45, watch), nod = lerp(lerp(.8, .1, gaze), -.05, watch); bone.head.quaternion.setFromAxisAngle(Y1, yaw).multiply(quat().setFromAxisAngle(Z1, -nod));
  face(idle % 3.7 > 3.58 ? 'shut' : 'set', man.girl);
}
pose.P = [];
// 上がったあと。前（+x）がカメラを向く。good で跳ねて喜び、そうでなければ肩を落とす
function react(good, t) {
  stick.visible = false; const u = smooth(0, .35, t), hop = good ? abs(sin(t * 6.2)) * .13 * (t < 1.6 ? 1 : 0) * u : 0, sag = good ? 0 : u, H = v(0, .885 + hop - sag * .015 - (good ? .03 * u : 0), 0), b = trunk(H, 0, sag * .06, good ? sin(t * 6.2) * .14 * u : 0, good ? -.08 * u : sag * .3); legs(H.clone().setY(H.y - hop), b.qp, .0, .13);
  if (hop) for (const s of ['L', 'R']) for (const n of ['thigh', 'shin', 'foot']) bone[n + s].position.y += hop;
  for (const [s, k] of [['L', -1], ['R', 1]]) { const sh = b.sh(s), low = sh.clone().add(v(.05 + sag * .05, -.53, k * .06)), high = sh.clone().add(good ? v(.16, .4 + sin(t * 12.4) * .03, k * .2) : low.clone().sub(sh)), p = mixV(low, high, u); armTo(s, sh, p, good ? v(.1, -.3, k) : v(-1, 0, k * .4), v(1)); }
  bone.head.quaternion.setFromAxisAngle(Y1, good ? 0 : sin(t * 1.8) * .16 * u).multiply(quat().setFromAxisAngle(Z1, good ? .12 * u : -.5 * u)); face(good ? 'joy' : 'sad', man.girl);
}
dress({ size: 1, shirt: '#1f5fbf', hat: '#ffffff' }); pose(0);
