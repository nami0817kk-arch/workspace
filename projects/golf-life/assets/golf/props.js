'use strict';
// 見せ場：見物の人・看板・ロープ・花・灯台・帆船。球には当たらない

/* ---------- 見物の人。打つ人の体を、立つ姿と喜ぶ姿の2枚に写し、いつもこちらへ向ける ---------- */
const FANS = 8, fansRT = new T.WebGLRenderTarget(192 * FANS, 768, { type: T.HalfFloatType, samples: 4, generateMipmaps: true, minFilter: T.LinearMipmapLinearFilter }), cheer = { value: 0 }; let cheerTill = 0; // この時刻まで、見物の人が喜ぶ
const fanMat = new T.ShaderMaterial({ transparent: true, uniforms: { ...mood, fans: { value: fansRT.texture }, cheer, time }, vertexShader: `attribute vec4 at; attribute float who; uniform float cheer, time; varying vec2 vU; varying float vD;
    void main() { vec2 d = normalize(cameraPosition.xz - at.xz); float up = step(.5, cheer); vU = vec2((who + position.x + .5) / ${FANS}., (position.y + up) * .5); vec3 p = vec3(at.x + d.y * position.x * 1.45 * at.w, at.y + (position.y * 2.9 - .1) * at.w + up * abs(sin(time * 7. + at.x * 3.)) * .16, at.z - d.x * position.x * 1.45 * at.w); vec4 q = viewMatrix * vec4(p, 1.); vD = -q.z; gl_Position = projectionMatrix * q; if (distance(at.xz, cameraPosition.xz) < 7.) gl_Position = vec4(2., 2., 2., 1.); }`,
  fragmentShader: `uniform sampler2D fans; uniform vec3 fogC, grade; uniform vec2 fogR; varying vec2 vU; varying float vD; void main() { vec4 c = texture2D(fans, vU); if (c.a < .3) discard; gl_FragColor = vec4(mix(c.rgb / c.a * grade, fogC, smoothstep(fogR.x, fogR.y, vD) * .9), smoothstep(.3, .75, c.a));\n#include <colorspace_fragment>\n}` });
function shootFans() {
  const shirts = ['#2f8a8f', '#d4574a', '#3f8f5f', '#e3b341', '#5a7cc0', '#a8558a', '#6a55a8', '#2f6790'] /* 生成りや白は、夕日で肌の色に見えるので使わない */, hairs = ['#2b2320', '#5a3a28', '#3a2c26', '#8a6a48', '#241f1e', '#4a3428', '#a9a39a', '#33261f'], hats = ['#ffffff', '#f3ead4', '#2f4f6f', '#ffffff', '#c94f3d', '#ffe9b0', '#5b7f4a', '#ffffff'], who = Object.keys(BODY);
  const vis = scene.children.map(o => o.visible), fog = scene.fog, c = new T.OrthographicCamera(-.725, .725, 2.8, -.1, .1, 20), at = man.position.clone(), turn = man.rotation.y; scene.children.forEach(o => o.visible = o === man || !!o.isLight); scene.fog = null; man.visible = true;
  man.position.set(0, 60, 0); sun.target.position.set(0, 60, 0); sun.position.set(6, 72, 9); gl.setRenderTarget(fansRT); gl.setClearColor(0, 0); gl.clear(); gl.autoClear = false;
  for (let i = 0; i < FANS; i++) for (let up = 0; up < 2; up++) {
    dress({ size: [1, .92, 1.02, .86, .97, .72, .95, 1][i], body: who[i % who.length], shirt: shirts[i], hair: hairs[i], hat: hats[i] }); man.rotation.y = -PI / 2 + (i % 3 - 1) * .35; react(up ? 'jump' : 'droop', up ? .8 + i * .07 : 0); face(up ? 'joy' : 'set');
    c.position.set(0, 60, 8); c.lookAt(0, 60, 0); fansRT.viewport.set(i * 192, up * 384, 192, 384); fansRT.scissor.copy(fansRT.viewport); fansRT.scissorTest = true; gl.setRenderTarget(fansRT); gl.render(scene, c);
  }
  fansRT.viewport.set(0, 0, 192 * FANS, 768); fansRT.scissorTest = false; gl.autoClear = true; gl.setRenderTarget(null); scene.fog = fog; scene.children.forEach((o, i) => o.visible = vis[i]); man.position.copy(at); man.rotation.y = turn;
}

/* ---------- 置く ---------- */
function sign(text, sub) { const [c, g] = paper(256, 160); g.fillStyle = '#23523a'; g.fillRect(0, 0, 256, 160); g.strokeStyle = '#e9dfc4'; g.lineWidth = 6; g.strokeRect(9, 9, 238, 142); g.fillStyle = '#fff'; g.textAlign = 'center'; g.font = '800 62px "Hiragino Maru Gothic ProN","Hiragino Sans","Noto Sans JP",sans-serif'; g.fillText(text, 128, 78); g.font = g.font.replace('62', '22'); g.fillText(sub, 128, 126); return tex(c); }
function setProps(i) {
  const q = rngOf(31 + i), add = (g, geo, m, x, y, z) => { const o = new T.Mesh(geo, m); o.position.set(x, y, z); g.add(o); return o; }, put = (g, x, f, y = height(x, f)) => { g.position.set(x, y, -f); hole.add(g); return g; }, wood = lam('#8a6a48'), white = lam('#f5f2ea');
  // ティーの看板・花壇・ロープ
  { const g = new T.Group(); for (const x of [-.5, .5]) add(g, new T.BoxGeometry(.08, 1.25, .08), wood, x, .55, 0).castShadow = true; add(g, new T.BoxGeometry(1.34, .86, .07), white, 0, 1.12, .06).castShadow = true; add(g, new T.PlaneGeometry(1.26, .78), new T.MeshBasicMaterial({ map: sign(`${i % 3 + (cfg.start ? 16 : 1)}番`, `パー${PAR}　${round(hypot(GREEN.x, GREEN.f))}ヤード`) }), 0, 1.12, .11); put(g, 2.35, 10.5).rotation.y = -.2; }
  for (const [x, f, n] of [[2.6, 10, 5], [-4.6, 9, 7], [5.2, 16, 7], [-7.5, 19, 7]]) for (let k = 0; k < n; k++) { const X = x + (k / (n - 1) - .5) * n * .32, F = f + (q() - .5) * .5; plant1(['bloom', 'bloom1', 'bloom2', 'bloom3'][floor(q() * 4)], X, height(X, F), F, .42 + q() * .22); }
  { const p = [], posts = []; for (const s of [-1, 1]) for (let k = 0; k < 9; k++) { const a = [s * (s > 0 ? 4.6 : 5.6) + s * k * .62, 17 + k * 4.2], y = height(...a); posts.push([a[0], y, a[1]]); if (k) { const o = posts.at(-2); for (let u = 0; u < 6; u++) for (const v of [u / 6, (u + 1) / 6]) p.push(lerp(o[0], a[0], v), lerp(o[1], y, v) + .8 - sin(v * PI) * .16, -lerp(o[2], a[1], v)); } }
    hole.add(new T.LineSegments(new T.BufferGeometry().setAttribute('position', new T.Float32BufferAttribute(p, 3)), new T.LineBasicMaterial({ color: '#f7f3e6' }))); const m = new T.InstancedMesh(new T.CylinderGeometry(.03, .04, .95, 6).translate(0, .4, 0), white, posts.length), o = new T.Matrix4(); posts.forEach(([x, y, f], k) => m.setMatrixAt(k, o.makeTranslation(x, y, -f))); m.computeBoundingSphere(); hole.add(m); }
  // 見物の人：ティーの左右のロープの外と、グリーンの奥
  { const at = [], who = [], stand = (x, f, s = 1) => { const y = height(x, f); if (y < SEA + .6 || surf(x, f) === 'sand') return; at.push(x, y, -f, s * (.96 + q() * .1)); who.push(((who.at(-1) ?? 0) + 1 + floor(q() * 3)) % FANS); };
    for (const s of [-1, 1]) for (let k = 0; k < 9; k++) { const f = 21 + k * 2.6 + q() * 1.6; stand(s * ((s > 0 ? 5.6 : 6.9) + (f - 17) * .148 + q() * 1.5), f); }
    const a0 = atan2(GREEN.x, GREEN.f); for (let k = 0; k < 16; k++) { const a = a0 + (k / 15 - .5) * 1.9, r = 1.5 + q() * .22; stand(GREEN.x + sin(a) * GREEN.rx * r, GREEN.f + cos(a) * GREEN.rf * r); }
    const g = new T.InstancedBufferGeometry(); g.index = quad.index; g.setAttribute('position', quad.attributes.position); g.setAttribute('at', new T.InstancedBufferAttribute(Float32Array.from(at), 4)); g.setAttribute('who', new T.InstancedBufferAttribute(Float32Array.from(who), 1)); g.instanceCount = who.length;
    const m = new T.Mesh(g, fanMat); m.frustumCulled = false; m.userData.keep = true; m.renderOrder = 1; hole.add(m);
    const d = new T.InstancedMesh(new T.CircleGeometry(.42, 14).rotateX(-PI / 2), new T.MeshBasicMaterial({ color: '#16301a', transparent: true, opacity: .42, depthWrite: false }), who.length), o = new T.Matrix4(); who.forEach((_, k) => d.setMatrixAt(k, o.makeTranslation(at[k * 4] + .12, at[k * 4 + 1] + .05, at[k * 4 + 2] - .1))); d.computeBoundingSphere(); hole.add(d);
    if (rain.visible) { const u = new T.InstancedMesh(new T.ConeGeometry(.78, .42, 10).translate(0, 2.55, 0), lam('#fff', { side: T.DoubleSide }), who.length), c = new T.Color(); who.forEach((w, k) => { u.setMatrixAt(k, o.makeTranslation(at[k * 4], at[k * 4 + 1] + (at[k * 4 + 3] - 1) * 2, at[k * 4 + 2])); u.setColorAt(k, c.set(['#d4574a', '#f4f1ea', '#4d8f6a', '#e3b341', '#6a86b8', '#3f4f5f', '#b06a92', '#f4f1ea'][w])); }); u.computeBoundingSphere(); hole.add(u); } } // 雨の日は傘
  const sea = HOLE.coves?.[0];
  if (HOLE.light) {
    const [bx, bf] = HOLE.light, g = new T.Group(), red = lam('#c8402f'); // 灯台
    add(g, new T.CylinderGeometry(1.5, 2.3, 13, 18), white, 0, 6.5, 0); add(g, new T.CylinderGeometry(1.78, 1.98, 2.6, 18), red, 0, 7.4, 0); add(g, new T.CylinderGeometry(2.1, 2.1, .35, 18), white, 0, 13.1, 0); add(g, new T.CylinderGeometry(1, 1, 1.9, 12), new T.MeshBasicMaterial({ color: '#ffeeb0' }), 0, 14.2, 0); add(g, new T.ConeGeometry(1.5, 1.5, 16), red, 0, 15.8, 0); put(g, bx, bf, max(SEA, height(bx, bf)) - .4);
  }
  const boat = (b, paint) => { add(b, new T.SphereGeometry(1, 16, 8, 0, PI * 2, PI / 2, PI / 2), paint, 0, .75, 0).scale.set(2.3, .9, .75); add(b, new T.CylinderGeometry(1, 1, .06, 20), wood, 0, .76, 0).scale.set(2.3, 1, .75); return b; };
  if (sea) for (const [dx, df, s, col] of [[-.25, -.35, 1.1, '#ffffff'], [.2, .15, 1.5, '#ffffff'], [.45, .55, 1.3, '#f2b8a2']]) { // 帆船
    const b = boat(new T.Group(), white), sail = (w, h, x) => { const p = new T.Shape(); p.moveTo(0, 0); p.lineTo(w, 0); p.lineTo(0, h); add(b, new T.ShapeGeometry(p), lam(col, { side: T.DoubleSide, emissive: '#555' }), x, .9, 0); }; add(b, new T.CylinderGeometry(.05, .06, 5.6, 6), wood, 0, 3.2, 0); sail(1.9, 4.6, .1); sail(-1.5, 3.9, -.1);
    const x = sea.x + dx * sea.rx, f = sea.f + df * sea.rf; b.scale.setScalar(s); if (height(x, f) < SEA - .6) { put(b, x, f, SEA); b.rotation.y = .4 - dx; }
  }
  if (HOLE.bridge) { // 赤いそり橋。x・f・向き・長さ
    const [x, f, turn, len] = HOLE.bridge, g = new T.Group(), red = lam('#c4452f'), n = 12, up = t => 2.6 * sin(t * PI);
    for (let k = 0; k < n; k++) { const t = (k + .5) / n, z = (t - .5) * len, tilt = atan2(up(t + .5 / n) - up(t - .5 / n), len / n); const o = add(g, new T.BoxGeometry(3.4, .22, len / n * 1.08), wood, 0, up(t), z); o.rotation.x = -tilt; for (const s of [-1.6, 1.6]) { add(g, new T.BoxGeometry(.14, .14, len / n * 1.08), red, s, up(t) + 1.05, z).rotation.x = -tilt; add(g, new T.BoxGeometry(.18, 1.25, .18), red, s, up(t) + .55, z); } }
    for (const z of [-.24, .24]) for (const s of [-1.3, 1.3]) add(g, new T.CylinderGeometry(.16, .16, 7, 8), red, s, -1.2, z * len);
    const e = len / 2, at = s => height(x + sin(turn) * e * s, f + cos(turn) * e * s); put(g, x, f, max(SEA + 1, (at(1) + at(-1)) / 2)).rotation.y = turn; g.castTree = true;
  }
  if (HOLE.barn) { // 赤い納屋と塔、白い柵
    const [x, f] = HOLE.barn, g = new T.Group(), red = lam('#a8402f'), roof = lam('#5a5f66'), p = new T.Shape(); [[-4.5, 0], [4.5, 0], [4.5, 4.6], [2.9, 7.2], [0, 8.6], [-2.9, 7.2], [-4.5, 4.6]].forEach(([a, b], k) => k ? p.lineTo(a, b) : p.moveTo(a, b));
    add(g, new T.ExtrudeGeometry(p, { depth: 12, bevelEnabled: false }), red, 0, -1, -6); for (const s of [-1, 1]) for (const [a, b, c, d] of [[4.9, 4.4, 2.85, 7.4], [3, 7.25, 0, 8.8]]) { const o = add(g, new T.BoxGeometry(hypot(a - c, d - b), .22, 12.8), roof, s * (a + c) / 2, (b + d) / 2 - 1, 0); o.rotation.z = -s * atan2(d - b, a - c); }
    add(g, new T.BoxGeometry(3, 3.6, .1), white, 0, .9, 6.02); add(g, new T.BoxGeometry(2.6, 3.2, .12), red, 0, .9, 6.03); add(g, new T.BoxGeometry(1.4, 1.4, .12), white, 0, 5.2, 6.03);
    add(g, new T.CylinderGeometry(1.8, 1.8, 11, 18), lam('#cdd3d8'), 7.2, 4.5, -2); add(g, new T.SphereGeometry(1.82, 18, 8, 0, 6.3, 0, PI / 2), roof, 7.2, 10, -2); put(g, x, f).rotation.y = x > 0 ? -.7 : .7; g.castTree = true;
    const rails = []; for (let k = 0; k < 22; k++) { const X = x + (k - 11) * 2.6, F = f - 11, y = height(X, F); if (abs(X - roadX(F)) < ROAD_W / 2 + 6 || rad(GREEN, X, F) < 1.7) continue; rails.push([X, y + .4, F, .14, 1.2], [X + 1.3, (y + height(X + 2.6, F)) / 2 + .8, F, 2.7, .12], [X + 1.3, (y + height(X + 2.6, F)) / 2 + .4, F, 2.7, .12]); }
    const m = new T.InstancedMesh(new T.BoxGeometry(1, 1, 1), white, max(1, rails.length)), o = new T.Object3D(); rails.forEach(([X, Y, F, w, h], k) => { o.position.set(X, Y, -F); o.scale.set(w, h, .1); o.updateMatrix(); m.setMatrixAt(k, o.matrix); }); m.computeBoundingSphere(); hole.add(m);
  }
  if (HOLE.look === DUNES) for (const [x, f, s] of [[-150, 330, 1], [-95, LAND.f1 + 90, 1.1], [30, LAND.f1 + 130, 1.1], [165, 380, 1]]) { // 沖の風車。風の強い年なので、速く回る
    const g = new T.Group(), hub = new T.Group(); add(g, new T.CylinderGeometry(.7, 1.5, 44, 12), white, 0, 22, 0); add(g, new T.BoxGeometry(1.8, 1.8, 5), white, 0, 44.4, -.6); add(hub, new T.SphereGeometry(1.1, 12, 8), white, 0, 0, 0); for (let k = 0; k < 3; k++) { const o = add(hub, new T.CylinderGeometry(.16, .75, 21, 6).translate(0, 10.8, 0), white, 0, 0, 0); o.scale.z = .35; o.rotation.z = k * 2.094; }
    hub.position.set(0, 44.4, 2.6); hub.children[0].onBeforeRender = () => { hub.rotation.z = x - time.value * 1.7; }; g.add(hub); g.scale.setScalar(s); put(g, x, f, SEA - 1).rotation.y = -x * .003;
  }
  if (HOLE.look === LAKE) { // 桟橋と、こぎ舟
    const l = HOLE.lakes[0], s = l.x > roadX(l.f) ? 1 : -1, x = l.x + s * l.rx * .98, g = new T.Group(); for (let k = 0; k < 14; k++) add(g, new T.BoxGeometry(.9, .14, 2.6), wood, k * .95 - 6, .75, 0); for (let k = 0; k < 4; k++) for (const z of [-1.2, 1.2]) add(g, new T.CylinderGeometry(.13, .13, 4, 7), wood, k * 3.8 - 5.6, -.4, z); put(g, x - s * 5, l.f, SEA).rotation.y = s > 0 ? 0 : PI;
    [[.62, -.06, '#c4553d'], [.5, .12, '#f0e6cf'], [.1, .45, '#4f7f9a']].forEach(([u, v, c], k) => { const X = l.x + s * u * l.rx, F = l.f + v * l.rf; if (height(X, F) < SEA - .8) put(boat(new T.Group(), lam(c)), X, F, SEA - .1).rotation.y = k * 1.1 + .3; });
  }
  if (HOLE.look === ISLE) for (const [u, v, k] of [[.55, .62, 0], [.34, .7, 1], [-.36, .74, 2]]) { // 水の上の、草ぶきの家
    const x = sea.x + u * sea.rx, f = sea.f + v * sea.rf; if (height(x, f) > SEA - .5) continue; const g = new T.Group(), straw = lam('#b8935a'); for (const X of [-2, 2]) for (const Z of [-2, 2]) add(g, new T.CylinderGeometry(.16, .16, 5, 7), wood, X, 0, Z); add(g, new T.BoxGeometry(6.4, .25, 6.4), wood, 0, 1.9, 0); add(g, new T.BoxGeometry(4.4, 2.5, 4.4), lam('#d9b98a'), 0, 3.2, 0); add(g, new T.PlaneGeometry(1.4, 1.9), lam('#5a3f2a'), 0, 3, 2.22); add(g, new T.ConeGeometry(4.5, 3.4, 10), straw, 0, 6, 0); put(g, x, f, SEA).rotation.y = k * .5;
  }
}
