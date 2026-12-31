'use strict';
// 見えるもの全部。three の座標は (x, y, -f)。

const $ = i => document.getElementById(i), T = THREE, V = (x, y, f) => new T.Vector3(x, y, -f);
const gl = new T.WebGLRenderer({ canvas: $('gl'), antialias: false });
gl.shadowMap.enabled = true; gl.shadowMap.type = T.PCFSoftShadowMap;
const scene = new T.Scene(), cam = new T.PerspectiveCamera(56, 1, .1, 2600);
scene.fog = new T.Fog('#b4c6dc', 190, 1250);
const dome = new T.HemisphereLight('#bcd4f6', '#6f7f4c', 1.25); scene.add(dome);
const sun = new T.DirectionalLight('#fff1dc', 2.9);
sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); sun.shadow.bias = -.002;
Object.assign(sun.shadow.camera, { left: -6, right: 6, top: 6, bottom: -6, near: 1, far: 90 }); scene.add(sun, sun.target);

const paper = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return [c, c.getContext('2d', { willReadFrequently: true })]; }; // 手元で描くほうが、GPUへ早く渡せる
const lam = (color, o = {}) => new T.MeshLambertMaterial({ color, ...o });

/* ---------- 地面の色 ---------- */
const PX = 6; let hole = new T.Group(), LW, LF, ground, kinds;
scene.add(hole);
function paintGround() {
  let g; [ground, g] = paper(LW * PX, LF * PX); const K = 4, [kc, kg] = paper(LW * K, LF * K); kinds = kc; kg.fillStyle = '#f00'; kg.fillRect(0, 0, kc.width, kc.height); kg.lineCap = kg.lineJoin = 'round';
  const X = x => (x - LAND.x0) * PX, F = f => (LAND.f1 - f) * PX, r = rngOf(9);
  const blob = (o, k) => { g.beginPath(); for (let i = 0; i < 60; i++) { const a = i / 30 * PI, w = wob(o, a) * k; g.lineTo(X(o.x + cos(a) * w * o.rx), F(o.f + sin(a) * w * o.rf)); } g.closePath(); };
  const line = w => { g.beginPath(); road.forEach(p => g.lineTo(X(p[0]), F(p[1]))); g.lineWidth = w * PX; g.stroke(); };
  g.fillStyle = HOLE.look.grass; g.fillRect(0, 0, ground.width, ground.height);
  g.lineCap = g.lineJoin = 'round';
  const L = HOLE.look, mow = L.mow ?? ['#8aae52', '#6d9740']; g.strokeStyle = L.fringe ?? '#5f8a3a'; line(ROAD_W + 5);
  { const N = 256, [sq, q] = paper(N, N); q.fillStyle = mow[0]; q.fillRect(0, 0, N, N); q.fillStyle = mow[1]; q.globalAlpha = .5; q.fillRect(0, 0, N / 2, N); q.fillRect(0, 0, N, N / 2); // 刈り目。道の向きに斜めに、行きと帰りで2回刈った市松
    const p = g.createPattern(sq, 'repeat'), [a, b] = road; p.setTransform(new DOMMatrix().translate(X(0), F(0)).rotate(atan2(b[0] - a[0], b[1] - a[1]) * 180 / PI + 45).scale(PX * 13 / N)); line(ROAD_W + .7); g.strokeStyle = mow[1]; g.stroke(); g.strokeStyle = p; line(ROAD_W); }
  blob(GREEN, 1.22); g.fillStyle = L.mow ? mow[1] : '#769f45'; g.fill();
  const [s2, c2] = paper(48, 48); c2.fillStyle = '#97ba5d'; c2.fillRect(0, 0, 48, 48); c2.fillStyle = 'rgba(214,236,140,.2)'; c2.fillRect(0, 0, 24, 48); c2.fillRect(0, 0, 48, 24); // 縦と横に刈る
  const cut = g.createPattern(s2, 'repeat'); cut.setTransform(new DOMMatrix().rotate(33).scale(.5)); blob(GREEN, 1.03); g.fillStyle = '#6f9a42'; g.fill(); blob(GREEN, 1); g.fillStyle = cut; g.fill();
  for (const b of SANDS) { blob(b, 1.1); g.fillStyle = L.fringe ?? '#5c8438'; g.fill(); blob(b, 1.025); g.fillStyle = '#6a5433'; g.fill(); blob(b, 1); g.fillStyle = L.ash ?? '#ecdfc0'; g.fill(); for (let k = 0; k < 7; k++) { blob(b, 1 - k * .022); g.strokeStyle = `rgba(122,92,54,${.17 - k * .022})`; g.lineWidth = PX * .5; g.stroke(); } } // ふちの土と、壁の下の影
  // ティー。角の丸い台に、縦の刈り目と、少し長い芝のふち
  const mat = (g, k, e) => { g.beginPath(); g.roundRect((-5 - e - LAND.x0) * k, (LAND.f1 - 5.4 - e) * k, (10 + e * 2) * k, (15 + e * 2) * k, (2.6 + e) * k); };
  mat(g, PX, 1.1); g.fillStyle = L.fringe ?? '#4f7a33'; g.fill(); g.save(); mat(g, PX, 0); g.clip(); for (let i = 0; i < 6; i++) { g.fillStyle = i % 2 ? '#6f9443' : '#8cad57'; g.fillRect(X(-5 + i * 10 / 6), F(6), 10 / 6 * PX + 1, 17 * PX); } g.restore();
  // 木の根もとは暗い
  { const [c, k] = paper(64, 64), h = k.createRadialGradient(32, 32, 0, 32, 32, 32); h.addColorStop(0, 'rgba(14,30,12,.62)'); h.addColorStop(.45, 'rgba(14,30,12,.36)'); h.addColorStop(1, 'rgba(14,30,12,0)'); k.fillStyle = h; k.fillRect(0, 0, 64, 64); g.globalAlpha = L.roof ? .45 : 1; for (const t of TREES) { const R = t.s * (t.pine ? 2.3 : 3.2) * PX; g.drawImage(c, X(t.x) - R, F(t.f) - R, R * 2, R * 2); } g.globalAlpha = 1; }
  // 芝の別：赤は深い芝、緑は砂、青はグリーン、黒は短い芝
  const kb = (o, k, c) => { kg.fillStyle = c; kg.beginPath(); for (let i = 0; i < 60; i++) { const a = i / 30 * PI, w = wob(o, a) * k; kg.lineTo((o.x + cos(a) * w * o.rx - LAND.x0) * K, (LAND.f1 - o.f - sin(a) * w * o.rf) * K); } kg.fill(); };
  // 深い芝は、短い芝から離れるほど濃い赤（phys.js の deep と同じ深さ）
  for (const [e, c] of [[13, '#d80000'], [10, '#b50000'], [7, '#930000'], [4.5, '#770000'], [2.5, '#5c0000'], [0, '#000']]) { if (e) kb(GREEN, 1.22 + e / min(GREEN.rx, GREEN.rf), c); kg.strokeStyle = c; kg.lineWidth = (ROAD_W + e * 2) * K; kg.beginPath(); road.forEach(p => kg.lineTo((p[0] - LAND.x0) * K, (LAND.f1 - p[1]) * K)); kg.stroke(); }
  kb(GREEN, 1.22, '#000'); kb(GREEN, 1, '#00f'); for (const b of SANDS) { kb(b, 1.12, '#f00'); kb(b, 1, '#0f0'); } mat(kg, K, 1.1); kg.fillStyle = '#800'; kg.fill(); mat(kg, K, 0); kg.fillStyle = '#000'; kg.fill();
}
const tex = (c, rep) => { const t = new T.CanvasTexture(c); t.anisotropy = 8; if (rep) t.wrapS = t.wrapT = T.RepeatWrapping; else t.colorSpace = T.SRGBColorSpace; return t; };
function buildGround() {
  const geo = new T.PlaneGeometry(LW, LF, round(LW * .75), round(LF * .75)), p = geo.attributes.position; geo.rotateX(-PI / 2);
  for (let i = 0; i < p.count; i++) { const x = p.getX(i) + (LAND.x0 + LAND.x1) / 2, f = -p.getZ(i) + (LAND.f0 + LAND.f1) / 2; p.setXYZ(i, x, height(x, f), -f); }
  geo.computeVertexNormals(); for (let i = 0; i < p.count; i++) { const x = p.getX(i), f = -p.getZ(i); if (SANDS.some(s => by(s, x, f, 1) && rad(s, x, f) < 1) || by(GREEN, x, f, 1) && rad(GREEN, x, f) < 1) p.setY(i, p.getY(i) - .8); } // 細かい皿の下は沈める。光の向きを決めたあとに沈めないと、すぐ外の芝に三角の影が出る
  for (const s of SANDS) buildBowl(s); buildBowl(GREEN);
  readLand(ground, kinds); const mesh = new T.Mesh(geo, groundMat); mesh.userData.keep = true; mesh.receiveShadow = true; hole.add(mesh);
}

// 砂のくぼみと、グリーンの起伏。地面の網は粗いので、ここだけ細かい皿を重ねる。砂のふちは芝が少し盛り上がり、土の段で砂へ落ちる
function buildBowl(o) {
  const lawn = o === GREEN, wide = !lawn && o.rx > 20, A = lawn ? 110 : wide ? 180 : 72, far = 1 + 2.6 / min(o.rx, o.rf), rings = lawn ? [...Array.from({ length: 21 }, (_, i) => i / 20), 1.08, far] : [...(wide ? Array.from({ length: 22 }, (_, i) => i / 25) : [0, .3, .5, .65, .76, .84]), .9, .94, .97, .99, 1.012, 1.03, 1.08, 1.16, (1.16 + far) / 2, far], P = [], ix = [];
  for (const [n, k] of rings.entries()) for (let i = 0; i <= A; i++) { const a = i / A * 2 * PI, w = wob(o, a) * k, x = o.x + cos(a) * w * o.rx, f = o.f + sin(a) * w * o.rf; P.push(x, height(x, f) + (lawn ? .004 - (SANDS.some(s => rad(s, x, f) < 1) ? .8 : 0) : .012) + (k > 1 && !lawn ? .1 * (1 - smooth(1.03, far, k)) : 0), -f); if (n && i) { const c = n * (A + 1) + i, d = c - A - 1; ix.push(d - 1, c - 1, d, d, c - 1, c); } }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(new Float32Array(P.length / 3 * 2), 2)); g.setAttribute('soft', new T.Float32BufferAttribute(new Float32Array(P.length / 3).fill(lawn ? 0 : 1), 1)); g.setIndex(ix); g.computeVertexNormals();
  const N = g.attributes.normal; for (let n = 0; n < rings.length; n++) { const a = n * (A + 1), b = a + A, v = [0, 1, 2].map(k => N.array[a * 3 + k] + N.array[b * 3 + k]), l = hypot(...v) || 1; for (const c of [a, b]) N.setXYZ(c, v[0] / l, v[1] / l, v[2] / l); }
  const m = new T.Mesh(g, groundMat); m.userData.keep = true; m.receiveShadow = true; hole.add(m);
}

/* ---------- 木 ---------- */
function buildTrees() {
  const q = rngOf(77), L = HOLE.look, bush = L.bush ?? ['bush0', 'bush1', 'bush0', 'reed', 'bloom', 'bloom1', 'bloom2', 'bloom3'], away = (x, f) => abs(x - roadX(f)), inLand = (x, f) => x > LAND.x0 + 6 && x < LAND.x1 - 6 && f > LAND.f0 + 6 && f < LAND.f1 - 6;
  if (L.palm) setPalms(); else if (!L.bamboo) for (const t of TREES) plant1((t.pine ? 'fir' : 'oak') + floor(t.c * 2.999), t.x, t.y, t.f, t.s * (t.pine ? 10.5 : 7.4), L.tint ? L.oak[floor(t.a * 7) % 4] : '#fff', (t.pine ? L.fir : L.tint) ?? 0);
  // 木のまわりと林のふちに茂みと花、池のまわりに岩と葦
  for (const t of TREES) if (q() < .55) { const a = q() * 6.3, d = 1.5 + q() * 3, x = t.x + cos(a) * d, f = t.f + sin(a) * d; if (away(x, f) > ROAD_W / 2 + 7 && height(x, f) > SEA + .8) plant1(bush[floor(q() * bush.length)], x, height(x, f), f, 1 + q() * 1.1, '#e9eff6', L.fir ?? 0); }
  // 広い所に散らす草花。ひとかたまりごとに同じ種類
  if (L.deco) for (let i = 0, x, f, k; i < L.deco.n; i++) { if (i % 9 === 0) { x = lerp(LAND.x0, LAND.x1, q()); f = lerp(8, LAND.f1, q()); k = L.deco.kinds[floor(q() * L.deco.kinds.length)]; } const X = x + (q() - .5) * 11, F = f + (q() - .5) * 11; if (inLand(X, F) && away(X, F) > ROAD_W / 2 + 5 && nearTee(X, F) > 9 && rad(GREEN, X, F) > 1.6 && height(X, F) > SEA + .9 && !SANDS.some(s => rad(s, X, F) < 1.3)) plant1(k, X, height(X, F), F, L.deco.high * (.7 + q() * .7), L.deco.tint, L.deco.tone); }
  if (!L.palm) for (const c of HOLE.coves ?? []) for (let i = 0; i < 60; i++) { const a = i / 60 * 6.283 + q() * .1, k = wob(c, a) * (1 + q() * .09), x = c.x + cos(a) * c.rx * k, f = c.f + sin(a) * c.rf * k; if (x < LAND.x0 + 8 || x > LAND.x1 - 8 || f > LAND.f1 - 8 || away(x, f) < ROAD_W / 2 + 7 || rad(GREEN, x, f) < 1.6) continue; const s = slope(x, f); rock('crag', x, f, .42 + q() * .5, atan2(s[1], s[0]) + PI / 2, 1.1); }
  for (const l of HOLE.lakes) for (let i = 0, n = l.run ? 420 : 46; i < n; i++) { const a = i / n * 6.283 + q() * .1, k = wob(l, a), x = l.x + cos(a) * l.rx * k * 1.03, f = l.f + sin(a) * l.rf * k * 1.03, y = height(x, f); if (!inLand(x, f) || away(x, f) < ROAD_W / 2 + 5 || rad(GREEN, x, f) < 1.5 || y > SEA + 2.4) continue; if (q() < (l.run ? .22 : .5)) rock('stone', x, f, .8 + q() * 1.7, q() * 6.3); else plant1('reed', x, y, f, 1.3 + q()); }
  for (let i = 0; i < 260; i++) { const x = lerp(LAND.x0 + 4, LAND.x1 - 4, q()), f = lerp(6, LAND.f1 - 5, q()), y = height(x, f), s = slope(x, f); if (away(x, f) < ROAD_W / 2 + 12 || rad(GREEN, x, f) < 1.9 || y < SEA || SANDS.some(b => rad(b, x, f) < 1.5)) continue; if (y < SEA + 1.3 && rocks.crag.length < 14) rock('crag', x, f, .35 + q() * .3, atan2(s[1], s[0]) + PI / 2, 1.2); else if (i % 4 === 0) rock('stone', x, f, .4 + q() * 1.1, q() * 6.3); }
  // 町のコースは、まわりに家が並ぶ
  const r = rngOf(21), wall = ['#f3ead8', '#e9dcc4', '#dfe6e8', '#f0e0d0'], roof = ['#b0563f', '#56789a', '#866c58', '#5c8272'], homes = [], snowy = L.roof;
  for (let i = 0; i < 900 && homes.length < L.homes; i++) {
    const x = lerp(LAND.x0 + 9, LAND.x1 - 9, r()), f = lerp(5, LAND.f1 - 9, r()), e = min(x - LAND.x0, LAND.x1 - x, LAND.f1 - f);
    if (e > 24 || TREES.some(t => hypot(t.x - x, t.f - f) < 6) || homes.some(h => hypot(h[0] - x, h[1] - f) < 15)) continue;
    homes.push([x, f, i]);
  }
  if (homes.length) setHomes(homes.map(([x, f, i]) => [x, f, snowy ? '#8a6748' : wall[i % 4], snowy ?? roof[(i >> 2) % 4], atan2(roadX(f) - x, 60) * -.5]), !!snowy);
  // 土地のへりの林。見えるだけで、球の道からは遠い
  const canes = L.bamboo && [...TREES];
  if (!L.palm) for (let i = 0; i < 420; i++) { const s = q(), e = 3 + q() * 24, x = s < .25 ? LAND.x0 + e : s < .5 ? LAND.x1 - e : lerp(LAND.x0, LAND.x1, q()), f = s < .5 ? lerp(30, LAND.f1, q()) : LAND.f1 - e, y = height(x, f), pine = q() < L.pine, c = q(); if (y < SEA + 1.4 || away(x, f) < ROAD_W / 2 + 20 || rad(GREEN, x, f) < 2.6 || homes.some(h => hypot(h[0] - x, h[1] - f) < 9) || TREES.some(t => hypot(t.x - x, t.f - f) < 3)) continue; if (canes) { if (c < .5) canes.push({ x, y, f, s: .9 + q() * .5, a: q() * 6, c }); continue; } plant1((pine ? 'fir' : 'oak') + floor(c * 2.999), x, y, f, (.75 + q() * .5) * (pine ? 10.5 : 7.4), L.tint ? L.oak[floor(q() * 4)] : '#fff', (pine ? L.fir : L.tint) ?? 0); }
  if (canes) setBamboo(canes); growPlants(); setRocks();
}

/* ---------- 家。同じ形を、壁と屋根の色を変えて並べる ---------- */
const homeParts = (() => {
  const wall = [], roof = [], trim = [], glass = [], put = (to, g, x, y, z, rx = 0, color = '#fff') => { g = g.index ? g.toNonIndexed() : g; g.rotateX(rx).translate(x, y, z); to.push([g, new T.Color(color)]); return g; }, box = (...a) => new T.BoxGeometry(...a);
  const gable = (w, h, up, d) => { const p = new T.Shape(); p.moveTo(-w / 2, 0); p.lineTo(w / 2, 0); p.lineTo(w / 2, h); p.lineTo(0, h + up); p.lineTo(-w / 2, h); return new T.ExtrudeGeometry(p, { depth: d, bevelEnabled: false }); };
  const cover = (w, h, up, d, turn, x, z) => { for (const s of [-1, 1]) { const l = hypot(w / 2, up) + .6, a = atan2(up, w / 2), g = box(l, .22, d + 1); g.translate(-l / 2, 0, 0).rotateZ(a).translate(0, h + up + .12, 0); if (s < 0) g.rotateY(PI); put(roof, g.rotateY(turn), x, 0, z); } };
  put(wall, gable(7, 4.2, 2.5, 9).translate(0, 0, -4.5).rotateY(PI / 2), 0, 0, 0); cover(7, 4.2, 2.5, 9, PI / 2, 0, 0);
  put(wall, gable(3.6, 3.4, 1.6, 2.2), -2.2, 0, 3.2); cover(3.6, 3.4, 1.6, 2.2, 0, -2.2, 4.2);
  put(trim, box(9.3, .9, 7.3), 0, -.35, 0, 0, '#8b867c'); put(trim, box(3.8, .9, 2.3), -2.2, -.35, 4.35, 0, '#8b867c'); put(trim, box(.95, 2.6, .95), 2.6, 6.4, -1.2, 0, '#9a6552'); put(trim, box(1.15, .25, 1.15), 2.6, 7.7, -1.2, 0, '#d8d2c6');
  put(trim, box(1.25, 2.2, .12), -2.2, 1.15, 5.44, 0, '#6d4a32'); put(trim, box(1.5, .14, .5), -2.2, 2.4, 5.6, 0, '#f6f2e8');
  const window = (x, y, z, w, h, side = 0) => { const f = (a, b, c, dx, dy, dz) => side ? [box(c, b, a), x + dz * side, y + dy, z + dx] : [box(a, b, c), x + dx, y + dy, z + dz]; let [g, ...p] = f(w, h, .08, 0, 0, .04); put(glass, g, ...p); for (const [a, b, dx, dy] of [[w + .3, .16, 0, h / 2], [w + .3, .16, 0, -h / 2], [.16, h, -w / 2, 0], [.16, h, w / 2, 0], [.08, h, 0, 0], [w, .08, 0, 0]]) { [g, ...p] = f(a, b, .16, dx, dy, .06); put(trim, g, ...p, 0, '#fbf8f0'); } };
  window(1.4, 2.2, 3.5, 1.7, 1.5); window(3.4, 2.2, 3.5, 1.1, 1.5); for (const s of [-1, 1]) for (const z of [-1.7, 1.5]) window(4.5 * s, 2.3, z, 1.2, 1.4, s);
  const join = list => { const n = list.reduce((a, [g]) => a + g.attributes.position.count, 0), P = new Float32Array(n * 3), N = P.slice(), C = P.slice(), U = new Float32Array(n * 2); let o = 0; for (const [g, c] of list) { const k = g.attributes.position.count; P.set(g.attributes.position.array, o * 3); N.set(g.attributes.normal.array, o * 3); U.set(g.attributes.uv.array, o * 2); for (let i = 0; i < k; i++) c.toArray(C, (o + i) * 3); o += k; } const g = new T.BufferGeometry(); for (const [k, a, z] of [['position', P, 3], ['normal', N, 3], ['color', C, 3], ['uv', U, 2]]) g.setAttribute(k, new T.BufferAttribute(a, z)); return g; };
  const [tc, tg] = paper(64, 128); tg.fillStyle = '#fff'; tg.fillRect(0, 0, 64, 128); for (let i = 0; i < 16; i++) { tg.fillStyle = `rgba(0,0,0,${i % 2 ? .05 : .14})`; tg.fillRect(i * 4, 0, 4, 128); tg.fillStyle = 'rgba(0,0,0,.3)'; tg.fillRect(i * 4, 0, 1, 128); } for (let y = 0; y < 128; y += 8) { tg.fillStyle = 'rgba(0,0,0,.1)'; tg.fillRect((y / 8 % 2) * 4, y, 64, 1); } const tile = new T.CanvasTexture(tc); tile.colorSpace = T.SRGBColorSpace; tile.anisotropy = 8;
  return [[join(wall), lam('#fff')], [join(roof), lam('#fff', { map: tile })], [join(trim), lam('#fff', { vertexColors: true })], [join(glass), lam('#5f8299', { emissive: '#1c2c38' })]];
})(), lampGlass = lam('#ffd68a', { emissive: '#ffb957' });
function setHomes(list, lit) {
  const o = new T.Object3D(), c = new T.Color(); homeParts.forEach(([g, m], k) => { const h = new T.InstancedMesh(g, k === 3 && lit ? lampGlass : m, list.length); list.forEach(([x, f, w, r, a], i) => { o.position.set(x, height(x, f) - .2, -f); o.rotation.y = a; o.updateMatrix(); h.setMatrixAt(i, o.matrix); if (k < 2) h.setColorAt(i, c.set(k ? r : w)); }); h.computeBoundingSphere(); h.userData.shared = true; hole.add(h); });
}

/* ---------- 旗・球・印 ---------- */
const flag = new T.Group(), clothC = paper(192, 120), clothT = new T.CanvasTexture(clothC[0]), cloth = new T.Mesh(new T.PlaneGeometry(1.15, .72, 14, 4), new T.MeshBasicMaterial({ map: clothT, vertexColors: true, side: T.DoubleSide }));
clothT.colorSpace = T.SRGBColorSpace; clothT.anisotropy = 4; clothT.wrapS = T.RepeatWrapping; cloth.geometry.setAttribute('color', new T.BufferAttribute(new Float32Array(75 * 3).fill(1), 3));
{ // 旗ざお・穴の中・ふち。穴は、地面の絵のほうを丸く抜いてある（cupAt）
  const skin = (w, h, draw) => { const [c, g] = paper(w, h); draw(g); const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; return t; };
  const pole = new T.Mesh(new T.CylinderGeometry(.018, .03, 2.6, 14), lam('#fff', { map: skin(4, 256, g => { g.fillStyle = '#fbfaf4'; g.fillRect(0, 0, 4, 256); g.fillStyle = '#e2463a'; for (const y of [96, 160, 224]) g.fillRect(0, y, 4, 16); }) })); pole.position.y = 1.3; pole.castShadow = true;
  const wall = new T.Mesh(new T.CylinderGeometry(CUP, CUP, .36, 36, 1, true).translate(0, -.18, 0), lam('#fff', { side: T.BackSide, emissive: '#fff', emissiveMap: skin(4, 128, g => { const k = g.createLinearGradient(0, 0, 0, 128); k.addColorStop(0, '#000'); k.addColorStop(.12, '#000'); k.addColorStop(.13, '#6f6f6b'); k.addColorStop(.45, '#141514'); k.addColorStop(1, '#000'); g.fillStyle = k; g.fillRect(0, 0, 4, 128); }), map: skin(4, 128, g => { const k = g.createLinearGradient(0, 0, 0, 128); k.addColorStop(0, '#7a5c36'); k.addColorStop(.12, '#4a3722'); k.addColorStop(.13, '#ffffff'); k.addColorStop(.3, '#c9cac4'); k.addColorStop(.6, '#5f645e'); k.addColorStop(1, '#1c211d'); g.fillStyle = k; g.fillRect(0, 0, 4, 128); }) }));
  const floor = new T.Mesh(new T.CircleGeometry(CUP, 28), new T.MeshBasicMaterial({ color: '#1a211c' })), rim = new T.Mesh(new T.RingGeometry(CUP - .004, CUP + .016, 48), new T.MeshBasicMaterial({ color: '#f4f6ea', transparent: true, opacity: .8 })); floor.rotation.x = rim.rotation.x = -PI / 2; floor.position.y = -.35; rim.position.y = .012;
  const seat = new T.Mesh(new T.CylinderGeometry(.05, .06, .1, 14), lam('#cfd2cc')); seat.position.y = -.3; flag.add(pole, cloth, wall, floor, rim, seat); scene.add(flag);
}
function paintFlag(n) { const g = clothC[1], k = g.createLinearGradient(0, 0, 192, 0); k.addColorStop(0, '#d93a2b'); k.addColorStop(1, '#f5543f'); g.fillStyle = k; g.fillRect(0, 0, 192, 120); g.fillStyle = '#fff'; g.font = '900 84px "Hiragino Maru Gothic ProN","Hiragino Sans","Noto Sans JP",sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(n, 98, 64); clothT.needsUpdate = true; }
// 風になびかせる。波の向きで明るさを変える
function waveFlag(t, blow) { const p = cloth.geometry.attributes.position, c = cloth.geometry.attributes.color, uv = cloth.geometry.attributes.uv; for (let i = 0; i < p.count; i++) { const x = uv.getX(i) * 1.15, w = t * (4 + blow) - x * 5 + uv.getY(i) * .7, k = .1 + .015 * blow; p.setZ(i, sin(w) * k * x); p.setY(i, (uv.getY(i) - .5) * .72 - x * x * max(0, .22 - blow * .05)); c.setXYZ(i, ...Array(3).fill(clamp(.86 + cos(w) * .2 * min(1, x * 2), .55, 1.06))); } p.needsUpdate = c.needsUpdate = true; }
const ball = new T.Mesh(new T.SphereGeometry(.075, 18, 12), lam('#fff', { emissive: '#777' })); ball.castShadow = true; scene.add(ball);
const foeBall = new T.Mesh(ball.geometry, lam('#8fd8ff', { emissive: '#2a6f9a' })); foeBall.visible = false; scene.add(foeBall); // もう1人の球
// 芝のえぐれ。divot は打った所、dent は落ちた所
const scar = (w, l) => { const m = new T.Mesh(new T.CircleGeometry(1, 14), new T.MeshBasicMaterial({ color: '#5a4226', transparent: true, opacity: .75, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 })); m.scale.set(w, l, 1); m.visible = false; scene.add(m); return m; };
const divot = scar(.09, .2), dent = scar(.2, .26);
function mark(m, x, f) { const [nx, nf] = slope(x, f); m.position.set(x, height(x, f) + .03, -f); m.quaternion.setFromUnitVectors(new T.Vector3(0, 0, 1), new T.Vector3(-nx, 1, nf).normalize()); m.visible = true; }
// 砂にもぐった球のまわりの、くぼみと盛り上がり。砂の地面と同じ描き方で、球の所に作り直す
const nest = new T.Mesh(); nest.receiveShadow = true; nest.visible = false; nest.frustumCulled = false; scene.add(nest);
function buildNest(b) {
  nest.visible = surf(b.x, b.f) === 'sand'; if (!nest.visible) return; const k = b.sink ?? 0, R = .13 + k * .17, A = 28, P = [], ix = [], rings = [[0, -.5], [.45, -.42], [.75, -.1], [1, .5], [1.2, 1], [1.45, .8], [1.8, .3], [2.3, 0]];
  rings.forEach(([r, h], n) => { for (let i = 0; i <= A; i++) { const a = i / A * 2 * PI, u = r * R * (1 + .07 * sin(a * 3 + b.x) + .05 * sin(a * 5 + b.f)), x = b.x + cos(a) * u, f = b.f + sin(a) * u; P.push(x, height(x, f) + .024 + (n === 7 ? 0 : max(-.008, h * (.02 + k * .12) * (1 + .2 * sin(a * 4 + b.f * 3)))), -f); if (n && i) { const c = n * (A + 1) + i, d = c - A - 1; ix.push(d - 1, c - 1, d, d, c - 1, c); } } });
  const g = new T.BufferGeometry(), N = P.length / 3; g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(new Float32Array(N * 2), 2)); g.setAttribute('soft', new T.Float32BufferAttribute(new Float32Array(N).fill(1), 1)); g.setIndex(ix); g.computeVertexNormals(); nest.geometry.dispose(); nest.geometry = g; nest.material = groundMat;
}
const spot = new T.Mesh(new T.CircleGeometry(1, 20), new T.MeshBasicMaterial({ color: '#0c2a18', transparent: true, opacity: .4, depthWrite: false })); spot.rotation.x = -PI / 2; scene.add(spot); // 飛んでいる球の影
const aimG = new T.Group();
const ring = new T.Mesh(new T.RingGeometry(.72, 1, 40), new T.MeshBasicMaterial({ color: '#fff', transparent: true, opacity: .95, depthTest: false })), beam = new T.Mesh(new T.CylinderGeometry(.28, .5, 26, 12, 1, true), new T.MeshBasicMaterial({ color: '#ffcf33', transparent: true, opacity: .5, side: T.DoubleSide, depthWrite: false }));
ring.rotation.x = -PI / 2; ring.renderOrder = 5; beam.position.y = 13; aimG.add(ring, beam); aimG.visible = false; scene.add(aimG);
const arc = new T.Points(new T.BufferGeometry().setAttribute('position', new T.BufferAttribute(new Float32Array(90), 3)), new T.PointsMaterial({ color: '#fff', size: 4, sizeAttenuation: false, transparent: true, opacity: .9 })); arc.frustumCulled = false; arc.visible = false; scene.add(arc);

// 球の尾。カメラに向いた帯
const TAIL = 46, tailG = new T.BufferGeometry(), tailP = new Float32Array(TAIL * 9), tailC = new Float32Array(TAIL * 12);
{ const ix = []; for (let i = 0; i < TAIL - 1; i++) for (const k of [0, 1]) { const a = i * 3 + k; ix.push(a, a + 1, a + 3, a + 1, a + 4, a + 3); } tailG.setIndex(ix); tailG.setAttribute('position', new T.BufferAttribute(tailP, 3)); tailG.setAttribute('color', new T.BufferAttribute(tailC, 4)); }
const tail = new T.Mesh(tailG, new T.MeshBasicMaterial({ vertexColors: true, transparent: true, side: T.DoubleSide, depthWrite: false, fog: false, blending: T.AdditiveBlending })); tail.frustumCulled = false; scene.add(tail);
let tailPts = [], tailColor = new T.Color('#fff');
function drawTail() {
  const a = new T.Vector3(), b = new T.Vector3(), n = tailPts.length;
  for (let i = 0; i < TAIL; i++) {
    const p = tailPts[min(i, n - 1)] ?? ball.position, q = tailPts[min(i + 1, n - 1)] ?? p, k = n ? i / n : 0;
    a.subVectors(q, p); b.subVectors(cam.position, p); const w = b.length() * .0075 * k ** .8; a.cross(b).normalize().multiplyScalar(w);
    tailP.set([p.x + a.x, p.y + a.y, p.z + a.z, p.x, p.y, p.z, p.x - a.x, p.y - a.y, p.z - a.z], i * 9);
    const o = i >= n ? 0 : k ** 1.5 * .8, c = tailColor, m = k * .55; tailC.set([c.r, c.g, c.b, 0, lerp(c.r, 1, m), lerp(c.g, 1, m), lerp(c.b, 1, m), o, c.r, c.g, c.b, 0], i * 12); // 芯は明るく、ふちは消える
  }
  tailG.attributes.position.needsUpdate = tailG.attributes.color.needsUpdate = true;
}
// 会心の輪。打った所の地面を、光が走る
const light = stops => { const [c, g] = paper(128, 128), k = g.createRadialGradient(64, 64, 0, 64, 64, 64); for (const [a, o] of stops) k.addColorStop(a, `rgba(255,255,255,${o})`); g.fillStyle = k; g.fillRect(0, 0, 128, 128); return new T.CanvasTexture(c); };
const wave = new T.Mesh(new T.PlaneGeometry(2, 2).rotateX(-PI / 2), new T.MeshBasicMaterial({ map: light([[0, 0], [.55, .04], [.86, .35], [.93, 1], [.96, .5], [1, 0]]), transparent: true, depthWrite: false, fog: false }));
const halo = new T.Sprite(new T.SpriteMaterial({ map: light([[0, 1], [.12, .8], [.35, .22], [1, 0]]), transparent: true, depthWrite: false, depthTest: false, blending: T.AdditiveBlending, fog: false })); halo.visible = false; scene.add(halo); // halo は、会心の球がまとう光
wave.visible = false; wave.t = 1; scene.add(wave);
function shock(x, f, color) { wave.t = 0; wave.material.color.set(color); wave.position.set(x, height(x, f) + .06, -f); }
function moveWave(dt) { wave.t += dt / .5; wave.visible = wave.t < 1; if (!wave.visible) return; const k = 1 - (1 - wave.t) ** 3; wave.scale.setScalar(.2 + k * 3.4); wave.material.opacity = (1 - wave.t) * .9; }
// 足と球のすぐ下の、濃い影。[人の左右の足, 待つ人の左右の足, 球]
const pads = Array.from({ length: 5 }, () => { const m = new T.Mesh(new T.PlaneGeometry(1, 1).rotateX(-PI / 2), new T.MeshBasicMaterial({ map: light([[0, 1], [.35, .62], [1, 0]]), color: '#0b1c0e', transparent: true, opacity: .6, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3 })); m.renderOrder = 1; scene.add(m); return m; });
function movePads() {
  [[man, main], [peer, peer.body]].forEach(([g, B], i) => ['footL', 'footR'].forEach((n, k) => { const p = pads[i * 2 + k]; p.visible = g.visible && !!B; if (!p.visible) return; B.bone[n].getWorldPosition(tmp.position); const { x, y, z } = tmp.position, h = height(x, -z), up = clamp((y - h) * 2.2 - .15, 0, 1); p.position.set(x, h + .025, z); p.scale.setScalar(.5 + up * .3); p.material.opacity = .62 * (1 - up); }));
  const p = pads[4], b = ball.position, r = ball.scale.x * .075, h = height(b.x, -b.z), up = clamp((b.y - h - r) / (r * 4), 0, 1); p.visible = up < 1; p.position.set(b.x, h + .02, b.z); p.scale.setScalar(r * 3.4); p.material.opacity = .7 * (1 - up);
}
// はじける粒
const bits = []; const bitGeo = new T.SphereGeometry(1, 6, 5), mats = {};
function burst(x, y, f, color, n, speed, size, up = 1) {
  for (let i = 0; i < n; i++) { const m = new T.Mesh(bitGeo, mats[color] ??= new T.MeshBasicMaterial({ color })), a = Math.random() * 6.3, v = speed * (.4 + Math.random()); m.position.set(x, y, -f); m.scale.setScalar(size * (.5 + Math.random())); scene.add(m); bits.push({ m, vx: cos(a) * v, vy: up * speed * (.8 + Math.random()), vz: sin(a) * v, t: .8 }); }
}
function moveBits(dt) { for (let i = bits.length; i--;) { const b = bits[i]; b.t -= dt; b.vy -= 11 * dt; b.m.position.x += b.vx * dt; b.m.position.y += b.vy * dt; b.m.position.z += b.vz * dt; b.m.scale.multiplyScalar(1 - 1.6 * dt); if (b.t < 0) { scene.remove(b.m); bits.splice(i, 1); } } }

// グリーンの升目。粒が、低い方へ流れる
let grid = new T.Group(), beads, beadAt = [];
function buildGrid() {
  grid = new T.Group(); grid.visible = false; hole.add(grid); beadAt = [];
  const v = [], put = (x, f) => v.push(x, height(x, f) + .035, -f), ok = (x, f) => rad(GREEN, x, f) < .99;
  for (let i = -20; i <= 20; i += 1.5) for (let j = -20; j < 20; j += .5) for (const [x, f, x2, f2] of [[i, j, i, j + .5], [j, i, j + .5, i]]) { const a = GREEN.x + x, b = GREEN.f + f, c = GREEN.x + x2, d = GREEN.f + f2; if (ok(a, b) && ok(c, d)) { put(a, b); put(c, d); } }
  const ys = v.filter((_, i) => i % 3 === 1), lo = min(...ys), hi = max(...ys, lo + .3), low = new T.Color('#4fb4ff'), mid = new T.Color('#ffffff'), top = new T.Color('#ffb347'), hue = ys.flatMap(y => { const k = (y - lo) / (hi - lo) * 2 - 1; return mid.clone().lerp(k < 0 ? low : top, abs(k) * .9).toArray(); }); // 低い所は青、高い所は橙
  grid.add(new T.LineSegments(new T.BufferGeometry().setAttribute('position', new T.Float32BufferAttribute(v, 3)).setAttribute('color', new T.Float32BufferAttribute(hue, 3)), new T.LineBasicMaterial({ vertexColors: true, transparent: true, opacity: .5 })));
  for (let i = -19.5; i <= 20; i += 1.5) for (let j = -19.5; j <= 20; j += 1.5) { const x = GREEN.x + i, f = GREEN.f + j; if (ok(x, f)) { const s = slope(x, f); beadAt.push([x, f, -s[0], -s[1]]); } }
  beads = new T.InstancedMesh(new T.SphereGeometry(.05, 12, 8), new T.MeshBasicMaterial({ color: '#1583f0' }), beadAt.length); beads.frustumCulled = false; grid.add(beads);
}
const tmp = new T.Object3D();
// 粒は、坂が急なほど長い筋になる
function moveBeads(t) { beadAt.forEach(([x, f, sx, sf], i) => { const s = hypot(sx, sf) || 1, k = (t * s * 11 + i * .37) % 1.4 - .7, X = x + sx / s * k, F = f + sf / s * k; const u = sin((k + .7) / 1.4 * PI) ** .6; tmp.position.set(X, height(X, F) + .05, -F); tmp.rotation.y = -atan2(sx, sf); tmp.scale.set(u * .75, u * .5, u * (1 + min(2.4, s * 18))); tmp.updateMatrix(); beads.setMatrixAt(i, tmp.matrix); }); beads.instanceMatrix.needsUpdate = true; }

/* ---------- 地図 ---------- */
const mapC = $('map').getContext('2d'); let MK = 1, mapBase;
function drawMap(b, pin, aim, foe) {
  const X = x => (x - LAND.x0) * MK, F = f => (LAND.f1 - f) * MK, g = mapC; g.drawImage(mapBase, 0, 0);
  g.strokeStyle = '#fff'; g.lineWidth = 3; if (aim) { g.beginPath(); g.moveTo(X(b.x), F(b.f)); g.lineTo(X(aim.x), F(aim.f)); g.stroke(); }
  for (const [x, f, c, r] of [[...pin, '#e5402f', 8], ...(foe ? [[foe.x, foe.f, '#39b6ff', 7]] : []), [b.x, b.f, '#fff', 7]]) { g.beginPath(); g.arc(X(x), F(f), r, 0, 7); g.fillStyle = c; g.fill(); g.strokeStyle = '#12324a'; g.lineWidth = 2; g.stroke(); }
}
function buildMap() {
  MK = min(435 / LF, 222 / LW); const w = round(LW * MK), h = round(LF * MK), c = $('map'); let mb; [mapBase, mb] = paper(w, h); c.width = w; c.height = h; c.style.width = w / 3 + 'px';
  mb.drawImage(ground, 0, 0, w, h); const L2 = HOLE.look.tint ? HOLE.look.oak[0] : HOLE.look.palm ? '#4f8f3a' : '#2f6a34';
  for (const t of TREES) { mb.fillStyle = '#0d2b1660'; mb.beginPath(); mb.arc((t.x - LAND.x0) * MK + 1.5, (LAND.f1 - t.f) * MK + 2, 4.5, 0, 7); mb.fill(); mb.fillStyle = L2; mb.beginPath(); mb.arc((t.x - LAND.x0) * MK, (LAND.f1 - t.f) * MK, 4, 0, 7); mb.fill(); }
  const a = Math.ceil(w / 3), e = Math.ceil(h / 3), [lo, lg] = paper(a, e); for (let i = 0; i < a; i++) for (let j = 0; j < e; j++) { const y = height(LAND.x0 + (i * 3 + 1.5) / MK, LAND.f1 - (j * 3 + 1.5) / MK); if (y < SEA + 1) { lg.fillStyle = y < SEA ? '#2f9fd2' : '#f0dba6'; lg.fillRect(i, j, 1, 1); } } mb.imageSmoothingQuality = 'high'; mb.drawImage(lo, 0, 0, a * 3, e * 3); // 粗く塗って、なめらかに広げる
  mb.beginPath(); for (const [x, f, u, v] of obEdge) { mb.moveTo((x - LAND.x0) * MK, (LAND.f1 - f) * MK); mb.lineTo((u - LAND.x0) * MK, (LAND.f1 - v) * MK); }
  for (const [c, n] of [['#0d2b16', 8], ['#fff', 4]]) { mb.strokeStyle = c; mb.lineWidth = n; mb.stroke(); }
}
// ホールを入れ替える。前のホールの絵は捨てる
function buildHole(i) {
  setHole(i); hillTone.value.set(HOLE.look.hill); land.snow.value = +!!HOLE.look.roof; inland.value = HOLE.look.edge > 0 ? 1 : 0; peaks.value = HOLE.look.peaks; setDrift(HOLE.look.drift); LW = LAND.x1 - LAND.x0; LF = LAND.f1 - LAND.f0;
  scene.remove(hole); hole.traverse(o => { if (o.userData.shared) return o.dispose(); o.geometry?.dispose(); if (o.material && !o.userData.keep) { if (o.material.map) o.material.map.dispose(); o.material.dispose(); } o.dispose?.(); });
  hole = new T.Group(); scene.add(hole); paintGround(); buildGround(); setProps(i); buildTrees(); bakeShade(); buildGrid(); buildMap();
  for (const x of [-2.6, 2.6]) { const m = new T.Mesh(new T.SphereGeometry(.13, 12, 8), lam('#e5402f')); m.position.copy(V(x, height(x, .4) + .1, .4)); m.castShadow = true; hole.add(m); }
}
