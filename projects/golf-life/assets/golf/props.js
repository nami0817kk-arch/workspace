'use strict';
// 見せ場：見物の人・看板・ロープ・花・灯台・帆船。球には当たらない

/* ---------- 見物の人。打つ人の体を、立つ姿と喜ぶ姿の2枚に写し、いつもこちらへ向ける ---------- */
const FANS = 8, fansRT = new T.WebGLRenderTarget(192 * FANS, 768, { type: T.HalfFloatType, samples: 4, generateMipmaps: true, minFilter: T.LinearMipmapLinearFilter }), cheer = { value: 0 }; let cheerTill = 0; // この時刻まで、見物の人が喜ぶ
const fanMat = new T.ShaderMaterial({ transparent: true, uniforms: { ...mood, fans: { value: fansRT.texture }, cheer, time }, vertexShader: `attribute vec4 at; attribute float who; uniform float cheer, time; varying vec2 vU; varying float vD;
    void main() { vec2 d = normalize(cameraPosition.xz - at.xz); float up = step(.5, cheer); vU = vec2((who + position.x + .5) / ${FANS}., (position.y + up) * .5); vec3 p = vec3(at.x + d.y * position.x * 1.45 * at.w, at.y + (position.y * 2.9 - .1) * at.w + up * abs(sin(time * 7. + at.x * 3.)) * .16, at.z - d.x * position.x * 1.45 * at.w); vec4 q = viewMatrix * vec4(p, 1.); vD = -q.z; gl_Position = projectionMatrix * q; }`,
  fragmentShader: `uniform sampler2D fans; uniform vec3 fogC, grade; uniform vec2 fogR; varying vec2 vU; varying float vD; void main() { vec4 c = texture2D(fans, vU); if (c.a < .3) discard; gl_FragColor = vec4(mix(c.rgb / c.a * grade, fogC, smoothstep(fogR.x, fogR.y, vD) * .9), smoothstep(.3, .75, c.a));\n#include <colorspace_fragment>\n}` });
function shootFans() {
  const shirts = ['#e9e4d6', '#d4574a', '#4d8f6a', '#e3b341', '#6a86b8', '#b06a92', '#f4f1ea', '#3f6f8f'], hairs = ['#2b2320', '#5a3a28', '#3a2c26', '#8a6a48', '#241f1e', '#4a3428', '#a9a39a', '#33261f'], hats = ['#ffffff', '#f3ead4', '#2f4f6f', '#ffffff', '#c94f3d', '#ffe9b0', '#5b7f4a', '#ffffff'], who = Object.keys(BODY);
  const vis = scene.children.map(o => o.visible), fog = scene.fog, c = new T.OrthographicCamera(-.725, .725, 2.8, -.1, .1, 20), at = man.position.clone(), turn = man.rotation.y; scene.children.forEach(o => o.visible = o === man || !!o.isLight); scene.fog = null; man.visible = true;
  man.position.set(0, 60, 0); sun.target.position.set(0, 60, 0); sun.position.set(6, 72, 9); gl.setRenderTarget(fansRT); gl.setClearColor(0, 0); gl.clear(); gl.autoClear = false;
  for (let i = 0; i < FANS; i++) for (let up = 0; up < 2; up++) {
    dress({ size: [1, .92, 1.02, .86, .97, .72, .95, 1][i], body: who[i % who.length], shirt: shirts[i], hair: hairs[i], hat: hats[i] }); man.rotation.y = -PI / 2 + (i % 3 - 1) * .35; react(!!up, up ? .8 + i * .07 : 0); face(up ? 'joy' : 'set');
    c.position.set(0, 60, 8); c.lookAt(0, 60, 0); fansRT.viewport.set(i * 192, up * 384, 192, 384); fansRT.scissor.copy(fansRT.viewport); fansRT.scissorTest = true; gl.setRenderTarget(fansRT); gl.render(scene, c);
  }
  fansRT.viewport.set(0, 0, 192 * FANS, 768); fansRT.scissorTest = false; gl.autoClear = true; gl.setRenderTarget(null); scene.fog = fog; scene.children.forEach((o, i) => o.visible = vis[i]); man.position.copy(at); man.rotation.y = turn;
}

/* ---------- 置く ---------- */
function sign(text, sub) { const [c, g] = paper(256, 160); g.fillStyle = '#23523a'; g.fillRect(0, 0, 256, 160); g.strokeStyle = '#e9dfc4'; g.lineWidth = 6; g.strokeRect(9, 9, 238, 142); g.fillStyle = '#fff'; g.textAlign = 'center'; g.font = '800 62px "Hiragino Maru Gothic ProN","Hiragino Sans","Noto Sans JP",sans-serif'; g.fillText(text, 128, 78); g.font = g.font.replace('62', '22'); g.fillText(sub, 128, 126); return tex(c); }
function setProps(i) {
  const q = rngOf(31 + i), shore = HOLE.look === SHORE, add = (g, geo, m, x, y, z) => { const o = new T.Mesh(geo, m); o.position.set(x, y, z); g.add(o); return o; }, put = (g, x, f, y = height(x, f)) => { g.position.set(x, y, -f); hole.add(g); return g; }, wood = lam('#8a6a48'), white = lam('#f5f2ea');
  // ティーの看板・花壇・ロープ
  { const g = new T.Group(); for (const x of [-.5, .5]) add(g, new T.BoxGeometry(.08, 1.25, .08), wood, x, .55, 0).castShadow = true; add(g, new T.BoxGeometry(1.34, .86, .07), white, 0, 1.12, .06).castShadow = true; add(g, new T.PlaneGeometry(1.26, .78), new T.MeshBasicMaterial({ map: sign(`${i % 3 + 1}番`, `パー${PAR}　${round(hypot(GREEN.x, GREEN.f))}ヤード`) }), 0, 1.12, .11); put(g, 2.35, 10.5).rotation.y = -.2; }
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
  if (shore) {
    const c = HOLE.coves[0], [bx, bf] = HOLE.light, g = new T.Group(), red = lam('#c8402f'); // 灯台
    add(g, new T.CylinderGeometry(1.5, 2.3, 13, 18), white, 0, 6.5, 0); add(g, new T.CylinderGeometry(1.78, 1.98, 2.6, 18), red, 0, 7.4, 0); add(g, new T.CylinderGeometry(2.1, 2.1, .35, 18), white, 0, 13.1, 0); add(g, new T.CylinderGeometry(1, 1, 1.9, 12), new T.MeshBasicMaterial({ color: '#ffeeb0' }), 0, 14.2, 0); add(g, new T.ConeGeometry(1.5, 1.5, 16), red, 0, 15.8, 0); put(g, bx, bf, max(SEA, height(bx, bf)) - .4);
    for (const [dx, df, s, col] of [[-.25, -.35, 1.1, '#ffffff'], [.2, .15, 1.5, '#ffffff'], [.45, .55, 1.3, '#f2b8a2']]) { // 帆船
      const b = new T.Group(), sail = (w, h, x) => { const p = new T.Shape(); p.moveTo(0, 0); p.lineTo(w, 0); p.lineTo(0, h); add(b, new T.ShapeGeometry(p), lam(col, { side: T.DoubleSide, emissive: '#555' }), x, .9, 0); }; add(b, new T.CylinderGeometry(.05, .06, 5.6, 6), wood, 0, 3.2, 0); const hull = add(b, new T.SphereGeometry(1, 16, 8, 0, PI * 2, PI / 2, PI / 2), white, 0, .75, 0); hull.scale.set(2.3, .9, .75); add(b, new T.CylinderGeometry(1, 1, .06, 20), wood, 0, .76, 0).scale.set(2.3, 1, .75); sail(1.9, 4.6, .1); sail(-1.5, 3.9, -.1);
      const x = c.x + dx * c.rx, f = c.f + df * c.rf; b.scale.setScalar(s); if (height(x, f) < SEA - .6) { put(b, x, f, SEA); b.rotation.y = .4 - dx; } }
  }
}
