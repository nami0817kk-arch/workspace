'use strict';
// 見えるもの全部。three の座標は (x, y, -f)。
const $ = i => document.getElementById(i), T = THREE, V = (x, y, f) => new T.Vector3(x, y, -f);
const gl = new T.WebGLRenderer({ canvas: $('gl'), antialias: true });
gl.shadowMap.enabled = true; gl.shadowMap.type = T.PCFSoftShadowMap;
const scene = new T.Scene(), cam = new T.PerspectiveCamera(56, 1, .1, 2600);
scene.fog = new T.Fog('#bfe6f7', 230, 1100);
scene.add(new T.HemisphereLight('#e8f7ff', '#7fae5a', 1.7));
const sun = new T.DirectionalLight('#fff0cf', 2.3), SUN = new T.Vector3(-26, 34, 16);
sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); sun.shadow.bias = -.002;
Object.assign(sun.shadow.camera, { left: -6, right: 6, top: 6, bottom: -6, near: 1, far: 90 }); scene.add(sun, sun.target);

const paper = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return [c, c.getContext('2d', { willReadFrequently: true })]; }; // 手元で描くほうが、GPUへ早く渡せる
const lam = (color, o = {}) => new T.MeshLambertMaterial({ color, ...o });

/* ---------- 地面の色 ---------- */
const PX = 5; let hole = new T.Group(), LW, LF, ground;
scene.add(hole);
function paintGround() {
  let g; [ground, g] = paper(LW * PX, LF * PX);
  const X = x => (x - LAND.x0) * PX, F = f => (LAND.f1 - f) * PX, r = rngOf(9);
  const blob = (o, k) => { g.beginPath(); for (let i = 0; i < 60; i++) { const a = i / 30 * PI, w = wob(o, a) * k; g.lineTo(X(o.x + cos(a) * w * o.rx), F(o.f + sin(a) * w * o.rf)); } g.closePath(); };
  const line = w => { g.beginPath(); road.forEach(p => g.lineTo(X(p[0]), F(p[1]))); g.lineWidth = w * PX; g.stroke(); };
  g.fillStyle = HOLE.look.grass; g.fillRect(0, 0, ground.width, ground.height);
  for (let i = 0; i < 1500; i++) { g.fillStyle = r() < .5 ? 'rgba(38,112,46,.16)' : 'rgba(150,190,70,.13)'; g.beginPath(); g.ellipse(r() * ground.width, r() * ground.height, 8 + r() * 44, 6 + r() * 26, r() * 3, 0, 7); g.fill(); }
  for (const t of TREES) { g.fillStyle = 'rgba(14,52,30,.34)'; g.beginPath(); g.ellipse(X(t.x + 2.6 * t.s), F(t.f + 1.6 * t.s), 4.4 * t.s * PX, 2.7 * t.s * PX, -.55, 0, 7); g.fill(); }
  g.lineCap = g.lineJoin = 'round';
  g.strokeStyle = '#69b046'; line(ROAD_W + 5);
  const [s, c] = paper(24 * PX, 24 * PX); c.fillStyle = '#92d356'; c.fillRect(0, 0, 24 * PX, 24 * PX); c.fillStyle = '#80c64a'; c.fillRect(0, 0, 12 * PX, 24 * PX); // 刈り目
  const pat = g.createPattern(s, 'repeat'); pat.setTransform(new DOMMatrix().rotate(28)); g.strokeStyle = pat; line(ROAD_W);
  blob(GREEN, 1.22); g.fillStyle = '#7cc648'; g.fill();
  const [s2, c2] = paper(48, 48); c2.fillStyle = '#b6ea74'; c2.fillRect(0, 0, 48, 48); c2.fillStyle = '#aae268'; c2.fillRect(0, 0, 24, 24); c2.fillRect(24, 24, 24, 24);
  blob(GREEN, 1); g.fillStyle = g.createPattern(s2, 'repeat'); g.fill();
  for (const b of SANDS) { blob(b, 1.1); g.fillStyle = '#5f9d3d'; g.fill(); blob(b, 1); g.fillStyle = '#f7e6b4'; g.fill(); }
  g.fillStyle = '#8fd055'; g.fillRect(X(-5), F(5), 10 * PX, 10 * PX);
}
const [noise, n2] = paper(256, 256);
{ const r = rngOf(3), d = n2.createImageData(256, 256); for (let i = 0; i < d.data.length; i += 4) { const v = 128 + (r() + r() - 1) * 105; d.data[i] = d.data[i + 1] = d.data[i + 2] = v; d.data[i + 3] = 255; } n2.putImageData(d, 0, 0); }
const tex = (c, rep) => { const t = new T.CanvasTexture(c); t.anisotropy = 8; if (rep) t.wrapS = t.wrapT = T.RepeatWrapping; else t.colorSpace = T.SRGBColorSpace; return t; };
const grain = tex(noise, true);
function buildGround() {
  const geo = new T.PlaneGeometry(LW, LF, round(LW * .75), round(LF * .75)), p = geo.attributes.position; geo.rotateX(-PI / 2);
  for (let i = 0; i < p.count; i++) { const x = p.getX(i) + (LAND.x0 + LAND.x1) / 2, f = -p.getZ(i) + (LAND.f0 + LAND.f1) / 2; p.setXYZ(i, x, height(x, f), -f); }
  geo.computeVertexNormals();
  const m = new T.MeshLambertMaterial({ map: tex(ground) });
  m.onBeforeCompile = s => { // 近くでは芝の粒を、水ぎわでは砂浜を足す
    s.uniforms.grain = { value: grain };
    s.vertexShader = 'varying vec3 vP;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvP = position;');
    s.fragmentShader = 'varying vec3 vP; uniform sampler2D grain;\n' + s.fragmentShader.replace('#include <map_fragment>', `#include <map_fragment>
      float gr = texture2D(grain, vP.xz * .22).r * .6 + texture2D(grain, vP.xz * vec2(1.3, .5)).r * .4;
      diffuseColor.rgb *= .8 + gr * .4;
      diffuseColor.rgb = mix(vec3(.93, .82, .58) * (.9 + gr * .2), diffuseColor.rgb, smoothstep(-.35, .35, vP.y + (gr - .5) * .8));`);
  };
  const mesh = new T.Mesh(geo, m); mesh.receiveShadow = true; hole.add(mesh);
}

/* ---------- 海と空 ---------- */
const hills = new T.MeshBasicMaterial({ color: '#8fc4d8', fog: false });
const seaTex = (() => { const [c, g] = paper(256, 256), r = rngOf(6); g.fillStyle = '#2fa7d8'; g.fillRect(0, 0, 256, 256); for (let i = 0; i < 150; i++) { g.strokeStyle = r() < .4 ? 'rgba(255,255,255,.35)' : 'rgba(20,120,180,.3)'; g.lineWidth = 1 + r() * 2; const x = r() * 256, y = r() * 256, w = 8 + r() * 26; g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(x + w / 2, y - 4, x + w, y); g.stroke(); } const t = tex(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(160, 160); return t; })();
{ const m = new T.Mesh(new T.PlaneGeometry(4200, 4200), lam('#ffffff', { map: seaTex })); m.rotation.x = -PI / 2; m.position.set(0, SEA, -200); scene.add(m); }
{
  const g = new T.SphereGeometry(2200, 24, 16), p = g.attributes.position, c = new Float32Array(p.count * 3), a = new T.Color('#d8f1fa'), b = new T.Color('#3f9fe0'), k = new T.Color();
  for (let i = 0; i < p.count; i++) { k.copy(a).lerp(b, clamp(p.getY(i) / 1100, 0, 1) ** .7); c.set([k.r, k.g, k.b], i * 3); }
  g.setAttribute('color', new T.BufferAttribute(c, 3)); scene.add(new T.Mesh(g, new T.MeshBasicMaterial({ vertexColors: true, side: T.BackSide, fog: false })));
  const [cc, cg] = paper(256, 128), r = rngOf(12); for (const [x, y, s] of [[70, 82, 34], [112, 62, 46], [160, 70, 40], [198, 88, 28], [128, 90, 38]]) { const q = cg.createRadialGradient(x, y, s * .3, x, y, s); q.addColorStop(0, '#fff'); q.addColorStop(1, 'rgba(255,255,255,0)'); cg.fillStyle = q; cg.fillRect(0, 0, 256, 128); }
  const ct = tex(cc); for (let i = 0; i < 16; i++) { const s = new T.Sprite(new T.SpriteMaterial({ map: ct, fog: false, opacity: .92 })), q = -1.6 + i / 15 * 3.2 + r() * .1, d = 1500; s.position.set(sin(q) * d, 190 + r() * 420, -cos(q) * d); const w = 260 + r() * 300; s.scale.set(w, w / 2.3, 1); scene.add(s); }
  for (const [x, f, w, h] of [[-700, 1150, 420, 120], [-330, 1350, 360, 170], [420, 1250, 520, 130], [820, 1000, 300, 90]]) { const m = new T.Mesh(new T.SphereGeometry(1, 20, 10), hills); m.position.set(x, SEA, -f); m.scale.set(w, h, 120); scene.add(m); }
}

/* ---------- 木 ---------- */
function buildTrees() {
  const put = (list, geo, dy, color, k = 1) => {
    geo.translate(0, dy, 0); const m = new T.InstancedMesh(geo, lam('#fff'), list.length), o = new T.Object3D(), c = new T.Color();
    list.forEach((t, i) => { o.position.set(t.x, t.y - .2, -t.f); o.rotation.y = t.a; o.scale.set(t.s * k, t.s, t.s * k); o.updateMatrix(); m.setMatrixAt(i, o.matrix); m.setColorAt(i, c.set(color).offsetHSL((t.c - .5) * .05, 0, (t.c - .5) * .09)); });
    hole.add(m);
  };
  const pine = TREES.filter(t => t.pine), oak = TREES.filter(t => !t.pine);
  put(TREES, new T.CylinderGeometry(.24, .36, 3, 6), 1.5, '#8a5a36');
  put(pine, new T.ConeGeometry(2.5, 3.6, 9), 3.4, '#2c7a45'); put(pine, new T.ConeGeometry(2, 3.2, 9), 5.4, '#34894c'); put(pine, new T.ConeGeometry(1.4, 2.9, 9), 7.4, '#419a55');
  const puff = (r, x, y, z, color) => { const g = new T.IcosahedronGeometry(r, 2); g.translate(x, 0, z); put(oak, g, y, color); };
  const k = HOLE.look.oak; puff(2.1, 0, 4.4, 0, k[0]); puff(1.6, 1.3, 4.9, .6, k[1]); puff(1.55, -1.1, 5.2, -.6, k[2]); puff(1.4, .1, 6.2, .1, k[3]);
  // 町のコースは、まわりに家が並ぶ
  const r = rngOf(21), wall = ['#f3ead8', '#e9dcc4', '#dfe6e8', '#f0e0d0'], roof = ['#a8503c', '#4f6f8f', '#7a6250', '#55796a'], homes = [];
  for (let i = 0; i < 900 && homes.length < HOLE.look.homes; i++) {
    const x = lerp(LAND.x0 + 9, LAND.x1 - 9, r()), f = lerp(5, LAND.f1 - 9, r()), e = min(x - LAND.x0, LAND.x1 - x, LAND.f1 - f);
    if (e > 24 || TREES.some(t => hypot(t.x - x, t.f - f) < 6) || homes.some(h => hypot(h[0] - x, h[1] - f) < 15)) continue;
    homes.push([x, f]); const g = new T.Group(), a = new T.Mesh(new T.BoxGeometry(9, 5, 7), lam(wall[i % 4])), b = new T.Mesh(new T.ConeGeometry(7.4, 3.6, 4), lam(roof[(i >> 2) % 4]));
    a.position.y = 1.6; b.position.y = 5.8; b.rotation.y = PI / 4; b.scale.z = .82; g.add(a, b); for (const s of [-2.4, 2.4]) { const w = new T.Mesh(new T.PlaneGeometry(1.7, 1.6), lam('#6f94ab')); w.position.set(s, 2.2, 3.52); g.add(w); }
    g.position.copy(V(x, height(x, f), f)); hole.add(g);
  }
}

/* ---------- 旗・球・印 ---------- */
const flag = new T.Group(), cloth = new T.Mesh(new T.PlaneGeometry(1.15, .72, 8, 1), new T.MeshBasicMaterial({ color: '#f04a36', side: T.DoubleSide }));
{ const pole = new T.Mesh(new T.CylinderGeometry(.03, .03, 2.6, 6), lam('#fff')); pole.position.y = 1.3; cloth.position.set(.58, 2.2, 0); const cup = new T.Mesh(new T.CircleGeometry(CUP, 24), new T.MeshBasicMaterial({ color: '#10261a' })), rim = new T.Mesh(new T.RingGeometry(CUP, CUP + .035, 24), new T.MeshBasicMaterial({ color: '#fff' })); cup.rotation.x = rim.rotation.x = -PI / 2; cup.position.y = rim.position.y = .025; pole.castShadow = true; flag.add(pole, cloth, cup, rim); scene.add(flag); }
const ball = new T.Mesh(new T.SphereGeometry(.075, 18, 12), lam('#fff', { emissive: '#777' })); ball.castShadow = true; scene.add(ball);
const foeBall = new T.Mesh(ball.geometry, lam('#8fd8ff', { emissive: '#2a6f9a' })); foeBall.visible = false; scene.add(foeBall); // もう1人の球
const spot = new T.Mesh(new T.CircleGeometry(1, 20), new T.MeshBasicMaterial({ color: '#0c2a18', transparent: true, opacity: .4, depthWrite: false })); spot.rotation.x = -PI / 2; scene.add(spot); // 飛んでいる球の影
const aimG = new T.Group();
const ring = new T.Mesh(new T.RingGeometry(.72, 1, 40), new T.MeshBasicMaterial({ color: '#fff', transparent: true, opacity: .95, depthTest: false })), beam = new T.Mesh(new T.CylinderGeometry(.28, .5, 26, 12, 1, true), new T.MeshBasicMaterial({ color: '#ffcf33', transparent: true, opacity: .5, side: T.DoubleSide, depthWrite: false }));
ring.rotation.x = -PI / 2; ring.renderOrder = 5; beam.position.y = 13; aimG.add(ring, beam); aimG.visible = false; scene.add(aimG);
const arc = new T.Points(new T.BufferGeometry().setAttribute('position', new T.BufferAttribute(new Float32Array(90), 3)), new T.PointsMaterial({ color: '#fff', size: 4, sizeAttenuation: false, transparent: true, opacity: .9 })); arc.frustumCulled = false; arc.visible = false; scene.add(arc);

// 球の尾。カメラに向いた帯
const TAIL = 46, tailG = new T.BufferGeometry(), tailP = new Float32Array(TAIL * 6), tailC = new Float32Array(TAIL * 8);
{ const ix = []; for (let i = 0; i < TAIL - 1; i++) ix.push(i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2); tailG.setIndex(ix); tailG.setAttribute('position', new T.BufferAttribute(tailP, 3)); tailG.setAttribute('color', new T.BufferAttribute(tailC, 4)); }
const tail = new T.Mesh(tailG, new T.MeshBasicMaterial({ vertexColors: true, transparent: true, side: T.DoubleSide, depthWrite: false, fog: false })); tail.frustumCulled = false; scene.add(tail);
let tailPts = [], tailColor = new T.Color('#fff');
function drawTail() {
  const a = new T.Vector3(), b = new T.Vector3(), n = tailPts.length;
  for (let i = 0; i < TAIL; i++) {
    const p = tailPts[min(i, n - 1)] ?? ball.position, q = tailPts[min(i + 1, n - 1)] ?? p, k = n ? i / n : 0;
    a.subVectors(q, p); b.subVectors(cam.position, p); const w = b.length() * .0062 * k; a.cross(b).normalize().multiplyScalar(w);
    tailP.set([p.x + a.x, p.y + a.y, p.z + a.z, p.x - a.x, p.y - a.y, p.z - a.z], i * 6);
    const o = i >= n ? 0 : k * .85; tailC.set([tailColor.r, tailColor.g, tailColor.b, o, tailColor.r, tailColor.g, tailColor.b, o], i * 8);
  }
  tailG.attributes.position.needsUpdate = tailG.attributes.color.needsUpdate = true;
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
  grid.add(new T.LineSegments(new T.BufferGeometry().setAttribute('position', new T.Float32BufferAttribute(v, 3)), new T.LineBasicMaterial({ color: '#fff', transparent: true, opacity: .34 })));
  for (let i = -19.5; i <= 20; i += 1.5) for (let j = -19.5; j <= 20; j += 1.5) { const x = GREEN.x + i, f = GREEN.f + j; if (ok(x, f)) { const s = slope(x, f); beadAt.push([x, f, -s[0], -s[1]]); } }
  beads = new T.InstancedMesh(new T.SphereGeometry(.055, 6, 5), new T.MeshBasicMaterial({ color: '#0f6fd0' }), beadAt.length); beads.frustumCulled = false; grid.add(beads);
}
const tmp = new T.Object3D();
function moveBeads(t) { beadAt.forEach(([x, f, sx, sf], i) => { const s = hypot(sx, sf) || 1, k = (t * s * 11 + i * .37) % 1.4 - .7, X = x + sx / s * k, F = f + sf / s * k; tmp.position.set(X, height(X, F) + .06, -F); tmp.updateMatrix(); beads.setMatrixAt(i, tmp.matrix); }); beads.instanceMatrix.needsUpdate = true; }

/* ---------- 打つ人 ---------- */
const man = new T.Group(), body = new T.Group(), swing = new T.Group(); scene.add(man);
let head1, head2; const shirt = lam('#1f5fbf'), hat = lam('#ffffff'), skirt = lam('#24405f'), girl = new T.Group();
{
  const add = (g, geo, color, x, y, z, rz = 0, rx = 0) => { const m = new T.Mesh(geo, color.isMaterial ? color : lam(color)); m.position.set(x, y, z); m.rotation.set(rx, 0, rz); m.castShadow = true; g.add(m); return m; };
  const cap = (r, l) => new T.CapsuleGeometry(r, l, 4, 12);
  for (const z of [-.2, .2]) { add(man, cap(.105, .5), '#f3ead4', -1.02, .42, z, 0, z * .35); add(man, new T.SphereGeometry(.13, 10, 8), '#fff', -.96, .08, z * 1.25).scale.set(1.35, .7, .85); }
  add(body, cap(.2, .42), shirt, -.92, 1.12, 0, -.42); add(body, new T.SphereGeometry(.21, 14, 10), '#f3ead4', -1.02, .84, 0); // 上着と腰
  add(body, new T.SphereGeometry(.235, 18, 14), '#ffd9b5', -.62, 1.66, 0); add(body, new T.SphereGeometry(.245, 18, 10, 0, 7, 0, 1.5), hat, -.62, 1.7, 0, -.35);
  add(body, new T.CylinderGeometry(.2, .2, .03, 16), hat, -.46, 1.69, 0, -.35); add(body, new T.SphereGeometry(.2, 12, 10), '#5b3a22', -.68, 1.62, 0);
  // 女の人：後ろで結んだ髪と、短いスカート
  girl.add(add(body, cap(.075, .3), '#5b3a22', -.86, 1.5, 0, .5), add(body, new T.CylinderGeometry(.2, .31, .3, 14), skirt, -1.03, .74, 0)); body.add(girl);
  man.add(body); swing.position.set(-.74, 1.36, 0); man.add(swing);
  const len = hypot(.74, 1.34), arm = new T.Group(); swing.add(arm); arm.rotation.z = atan2(.74, 1.34);
  for (const z of [-.14, .14]) { const m = add(arm, cap(.062, .46), '#ffd9b5', 0, -.33, z * .55, 0, -z * .9); m.castShadow = true; add(arm, cap(.09, .12), shirt, 0, -.1, z, 0, -z * .9); }
  add(arm, new T.SphereGeometry(.085, 10, 8), '#fff', 0, -.62, 0); add(arm, new T.CylinderGeometry(.017, .013, len - .62, 6), '#444c55', 0, -(len + .62) / 2, 0);
  head1 = add(arm, new T.SphereGeometry(.11, 12, 8), '#e5402f', .05, -len + .04, 0); head1.scale.set(1.25, .7, .9); head2 = add(arm, new T.BoxGeometry(.17, .15, .045), '#cfd8de', .06, -len + .06, 0);
}
const AXIS = new T.Vector3(-1.34, -.74, 0).normalize(); // 振る面に垂直な軸。正に回すと後ろへ上がる
function pose(th) { swing.quaternion.setFromAxisAngle(AXIS, th); body.rotation.y = -th * .16; }

/* ---------- 地図 ---------- */
const mapC = $('map').getContext('2d'); let MK = 1, mapBase;
function drawMap(b, pin, aim, foe) {
  const X = x => (x - LAND.x0) * MK, F = f => (LAND.f1 - f) * MK, g = mapC; g.drawImage(mapBase, 0, 0);
  g.strokeStyle = '#fff'; g.lineWidth = 3; if (aim) { g.beginPath(); g.moveTo(X(b.x), F(b.f)); g.lineTo(X(aim.x), F(aim.f)); g.stroke(); }
  for (const [x, f, c, r] of [[...pin, '#e5402f', 8], ...(foe ? [[foe.x, foe.f, '#39b6ff', 7]] : []), [b.x, b.f, '#fff', 7]]) { g.beginPath(); g.arc(X(x), F(f), r, 0, 7); g.fillStyle = c; g.fill(); g.strokeStyle = '#12324a'; g.lineWidth = 2; g.stroke(); }
}
function buildMap() {
  MK = min(435 / LF, 222 / LW); const w = round(LW * MK), h = round(LF * MK), c = $('map'); let mb; [mapBase, mb] = paper(w, h); c.width = w; c.height = h; c.style.width = w / 3 + 'px';
  mb.drawImage(ground, 0, 0, w, h);
  for (let i = 0; i < w; i += 3) for (let j = 0; j < h; j += 3) { const h = height(LAND.x0 + (i + 1.5) / MK, LAND.f1 - (j + 1.5) / MK); if (h < SEA + 1) { mb.fillStyle = h < SEA ? '#2fa7d8' : '#f0dba6'; mb.fillRect(i, j, 3, 3); } }
}
// ホールを入れ替える。前のホールの絵は捨てる
function buildHole(i) {
  setHole(i); hills.color.set(HOLE.look.hill); LW = LAND.x1 - LAND.x0; LF = LAND.f1 - LAND.f0;
  scene.remove(hole); hole.traverse(o => { o.geometry?.dispose(); if (o.material) { if (o.material.map) o.material.map.dispose(); o.material.dispose(); } o.dispose?.(); });
  hole = new T.Group(); scene.add(hole); paintGround(); buildGround(); buildTrees(); buildGrid(); buildMap();
  for (const x of [-2.6, 2.6]) { const m = new T.Mesh(new T.SphereGeometry(.13, 12, 8), lam('#e5402f')); m.position.copy(V(x, height(x, .4) + .1, .4)); m.castShadow = true; hole.add(m); }
}
