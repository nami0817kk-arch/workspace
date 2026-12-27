// コート・観客・空・球・土ぼこり。手前が -z（自分）、奥が +z（相手）。長さは m、線の位置は実際のコートと同じ。
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { cel, ink, LIGHT } from './look.js';
import { people, CROWD } from './crowd.js';
import { buildLand, LANDS } from './land.js';
import { buildBase, SEASONS, EVE, NIGHT, RAIN } from './base.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
export const W = 4.115, D = 4.115 + 1.37, L = 11.885, S = 6.4;

function paint(w, h, f) { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; }
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const pick = a => a[Math.floor(rnd() * a.length)];

// ── 土地と天気 ──
const LOOK = { hard: { court: '#3a86c8', out: '#2a5f98', wall: 0x1c4470 }, clay: { court: '#cf6b3c', out: '#b85a30', wall: 0x23513f }, grass: { court: '#6fae4a', out: '#4f9139', wall: 0x20503a },
  // 本拠地のコート。古い町のものは色があせ、ひびが入っている
  old: { court: '#7f9f92', out: '#a39a86', wall: 0x5b6774 }, own: { court: '#2f8f9a', out: '#d8a25c', wall: 0x2f5a7c } };

export function buildCourt(scene) {
  const DIR = V(15, 8.6, -5).normalize(), sun = new THREE.DirectionalLight(0xffffff, 3); CROWD.uniforms.uDir.value = DIR; LIGHT.uSun.value = 3;
  sun.position.copy(DIR).multiplyScalar(34); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); Object.assign(sun.shadow.camera, { left: -17, right: 17, top: 10, bottom: -10, near: 4, far: 62 }); sun.shadow.bias = -.0004; sun.shadow.normalBias = .02; scene.add(sun);
  scene.fog = new THREE.Fog(0xffffff, 30, 120);
  // 空。上から地平へ3色、日の近くは明るい
  const sky = new THREE.Mesh(new THREE.SphereGeometry(180, 24, 16), new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, fog: false, uniforms: { a: { value: new THREE.Color() }, b: { value: new THREE.Color() }, c: { value: new THREE.Color() }, glow: { value: 1 }, d: { value: V(.35, .3, .9).normalize() } },
    vertexShader: 'varying vec3 p; void main() { p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: `uniform vec3 a, b, c, d; uniform float glow; varying vec3 p; void main() { vec3 n = normalize(p); float h = n.y; vec3 k = mix(c, b, smoothstep(.02, .24, h)); k = mix(k, a, smoothstep(.2, .7, h)); float s = max(dot(n, d), 0.); k += glow * vec3(1., .72, .4) * (pow(s, 14.) * .38 + pow(s, 260.) * .8); gl_FragColor = vec4(k, 1.);
      #include <colorspace_fragment>
    }` })); sky.renderOrder = -9; scene.add(sky);

  const land = buildLand(scene); let drawn = '';

  // 地面。色むら・刷毛目・こすれ跡まで1枚に描く
  const GW = 26, GH = 46, ground = document.createElement('canvas'); ground.width = 1536; ground.height = 2718; const gt = new THREE.CanvasTexture(ground); gt.colorSpace = THREE.SRGBColorSpace; gt.anisotropy = 16;
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(GW, GH), cel(0xffffff, { map: gt, rim: 0 })); floor.rotation.x = -Math.PI / 2; floor.receiveShadow = true; scene.add(floor);
  const skirt = new THREE.Mesh(new THREE.PlaneGeometry(90, 110), cel(0xffffff, { rim: 0 })); skirt.rotation.x = -Math.PI / 2; skirt.position.y = -.03; scene.add(skirt);
  function drawGround(surface) {
    if (drawn === surface) return; drawn = surface;
    const w = 1536, h = 2718, c = ground.getContext('2d'), k = w / GW, X = x => (x + GW / 2) * k, Y = z => (GH / 2 - z) * k, { court, out } = LOOK[surface]; seed = 11;
    c.globalAlpha = 1; c.fillStyle = out; c.fillRect(0, 0, w, h); c.fillStyle = surface === 'clay' ? out : court; c.fillRect(X(-D), Y(L), D * 2 * k, L * 2 * k);
    if (surface === 'clay') { c.fillStyle = court; c.fillRect(X(-D - 3), Y(L + 5.4), (D + 3) * 2 * k, (L + 5.4) * 2 * k); }
    if (surface === 'grass') for (let i = 0; i < 24; i++) { c.fillStyle = i % 2 ? 'rgba(255,255,210,.09)' : 'rgba(0,40,10,.10)'; c.fillRect(0, i * h / 24, w, h / 24); }
    // 大きなむら
    for (let i = 0; i < 90; i++) { const x = rnd() * w, y = rnd() * h, r = 30 + rnd() * 130, g = c.createRadialGradient(x, y, 0, x, y, r), l = rnd() < .5; g.addColorStop(0, l ? 'rgba(255,240,220,.07)' : 'rgba(10,20,50,.07)'); g.addColorStop(1, 'rgba(0,0,0,0)'); c.fillStyle = g; c.fillRect(x - r, y - r, r * 2, r * 2); }
    // 細かい粒
    for (let i = 0; i < 60000; i++) { c.fillStyle = rnd() < .5 ? 'rgba(255,255,255,.07)' : 'rgba(0,10,40,.08)'; c.fillRect(rnd() * w, rnd() * h, 1, 1); }
    if (surface === 'clay') for (let i = 0; i < 260; i++) { c.strokeStyle = `rgba(255,220,190,${.03 + rnd() * .05})`; c.lineWidth = 1 + rnd() * 2; const y = rnd() * h; c.beginPath(); c.moveTo(0, y); c.bezierCurveTo(w * .3, y + rnd() * 24 - 12, w * .7, y + rnd() * 24 - 12, w, y); c.stroke(); }
    // 後ろの線のあたりは踏まれて擦れている
    const mark = surface === 'clay' ? 'rgba(255,214,180,' : surface === 'grass' ? 'rgba(214,190,120,' : 'rgba(225,238,250,';
    for (let i = 0; i < 420; i++) { const s = rnd() < .5 ? -1 : 1, x = X((rnd() + rnd() + rnd() - 1.5) * 4.6), y = Y(s * (L + (rnd() + rnd() - .8) * 1.3)), a = (rnd() - .5) * .9, l = 6 + rnd() * 30; c.strokeStyle = mark + (.03 + rnd() * .08) + ')'; c.lineWidth = 1.5 + rnd() * 4; c.beginPath(); c.moveTo(x, y); c.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l); c.stroke(); }
    for (let i = 0; i < 60; i++) { c.fillStyle = mark + (.05 + rnd() * .09) + ')'; c.beginPath(); c.ellipse(X((rnd() - .5) * 7.4), Y((rnd() - .5) * 21), 2.2, 4.2, rnd(), 0, 7); c.fill(); }
    if (surface === 'old') for (let i = 0; i < 54; i++) { let x = rnd() * w, y = rnd() * h, q = rnd() * 6.28; const n = 6 + rnd() * 16, pts = [[x, y]]; for (let j = 0; j < n; j++) { q += (rnd() - .5) * 1.1; x += Math.cos(q) * 26; y += Math.sin(q) * 26; pts.push([x, y]); } for (const [col, lw] of [['rgba(255,250,235,.2)', 3.6], ['rgba(58,54,48,.8)', 1.7]]) { c.strokeStyle = col; c.lineWidth = lw; c.beginPath(); pts.forEach(([a, b], j) => j ? c.lineTo(a, b) : c.moveTo(a, b)); c.stroke(); } if (i % 3 === 0) { c.fillStyle = 'rgba(106,120,112,.55)'; c.fillRect(x - 60, y - 40, 90 + rnd() * 90, 60 + rnd() * 60); } }
    // 白線。ところどころかすれる
    c.fillStyle = '#fdfdf8'; const line = (x, z, lw, lh) => c.fillRect(X(x) - lw * k / 2, Y(z) - lh * k / 2, lw * k, lh * k);
    for (const s of [-1, 1]) { line(s * W, 0, .075, L * 2); line(s * D, 0, .075, L * 2); line(0, s * L, D * 2 + .075, .13); line(0, s * S, W * 2, .075); line(0, s * (L - .13), .075, .3); } line(0, 0, .075, S * 2);
    for (let i = 0, wear = surface === 'old' ? 20000 : 700; i < wear; i++) { const v = rnd() < .5, x = v ? pick([-W, W, -D, D]) : (rnd() - .5) * D * 2, z = v ? (rnd() - .5) * L * 2 : pick([-L, L, S, -S]); c.fillStyle = court; c.globalAlpha = .25 + rnd() * .3; c.fillRect(X(x) - 3 + rnd() * 6, Y(z) - 3 + rnd() * 6, 1 + rnd() * 2, 1 + rnd() * 2); } c.globalAlpha = 1;
    gt.needsUpdate = true;
  }

  const add = (geo, mat, x, y, z, line = 0) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.castShadow = m.receiveShadow = true; scene.add(m); if (line) m.add(new THREE.Mesh(geo, ink(line))); return m; };
  const box = (w, h, d, color, x, y, z, line) => add(new THREE.BoxGeometry(w, h, d), typeof color === 'number' ? cel(color) : color, x, y, z, line);
  // ネット。真ん中が少したるむ
  const net = paint(512, 64, (c, w, h) => { c.fillStyle = 'rgba(16,30,42,.30)'; c.fillRect(0, 0, w, h); c.strokeStyle = 'rgba(14,26,38,.95)'; c.lineWidth = 1.6; for (let i = 0; i < w; i += 6) { c.beginPath(); c.moveTo(i, 0); c.lineTo(i, h); c.stroke(); } for (let i = 0; i < h; i += 6) { c.beginPath(); c.moveTo(0, i); c.lineTo(w, i); c.stroke(); } }); net.wrapS = THREE.RepeatWrapping; net.repeat.x = 3;
  const NW = D * 2 + 1.8, sag = x => .914 + .156 * Math.pow(Math.abs(x) / (NW / 2), 1.6), ng = new THREE.PlaneGeometry(NW, 1, 40, 1), np = ng.attributes.position; for (let i = 0; i < np.count; i++) np.setY(i, np.getY(i) > 0 ? sag(np.getX(i)) : .02);
  const n = new THREE.Mesh(ng, new THREE.MeshBasicMaterial({ map: net, transparent: true, side: THREE.DoubleSide })); scene.add(n);
  add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(Array.from({ length: 21 }, (_, i) => { const x = (i / 20 - .5) * NW; return V(x, sag(x), 0); })), 60, .032, 6), cel(0xffffff), 0, 0, 0, .8); box(.06, .9, .02, 0xffffff, 0, .46, 0, .6);
  for (const s of [-1, 1]) { add(new THREE.CylinderGeometry(.05, .05, 1.1, 12), cel(0x2c3f52), s * NW / 2, .55, 0, 1); add(new THREE.SphereGeometry(.06, 12, 8), cel(0xf0b13a), s * NW / 2, 1.12, 0, .8); }

  // 壁と観客席
  const wall = cel(0x1c4470, { rim: 0 }), white = cel(0xf4f7fa, { rim: 0 }), stepM = cel(0xb9c3cf, { rim: 0, dusk: true }), chairM = cel(0xffffff, { rim: 0, dusk: true, side: THREE.DoubleSide }), roofM = cel(0xeef2f6, { rim: 0 }), poleM = cel(0xc4d2de, { rim: 0 });
  // 看板。3つめに大会の名前が入る
  const letter = title => (c, w, h) => { c.fillStyle = '#8a8a8a'; c.fillRect(0, 0, w, h); c.textAlign = 'center'; c.textBaseline = 'middle'; c.font = '900 76px "Hiragino Sans","Yu Gothic UI",sans-serif'; ['TENNIS LIFE', 'つるはし社', title, 'GAME SET'].forEach((t, i) => { const x = i * 512; c.fillStyle = '#fff'; for (const [a, b] of [[14, 20], [42, 8]]) { c.beginPath(); c.moveTo(x + a, h); c.lineTo(x + a + 44, 0); c.lineTo(x + a + 44 + b, 0); c.lineTo(x + a + b, h); c.fill(); } c.fillText(t, x + 296, h / 2 + 5, 380); }); };
  const NEXT = 'NEXT POINT', panel = paint(2048, 128, letter(NEXT)); let named = NEXT; panel.wrapS = THREE.RepeatWrapping;
  // base は床の高さ（2階席）、full は客の入り
  function stand(set, len, x, z, ry, rows, { base = 0, full = .93, roof = !!x || z < 0 } = {}) {
    const g = new THREE.Group(); g.position.set(x, base, z); g.rotation.y = ry; set.g.add(g); const put = (geo, mat, px, py, pz) => { const m = new THREE.Mesh(geo, mat); m.position.set(px, py, pz); m.receiveShadow = true; g.add(m); return m; };
    { const pt = panel.clone(); pt.repeat.x = len / 18; pt.needsUpdate = true; const pm = cel(0x1c4470, { map: pt, rim: 0 }); set.boards.push(pm); put(new THREE.PlaneGeometry(len, 1.15), pm, 0, .575, .01); } put(new THREE.PlaneGeometry(len, 1.7), wall, 0, .85, 0); put(new THREE.BoxGeometry(len, .1, .3), white, 0, 1.74, 0);
    const spots = [[], []], chairs = [];
    for (let i = 0; i < rows; i++) {
      const up = 1.7 + i * .56, back = -.55 - i * .82; put(new THREE.BoxGeometry(len, .56, .84), stepM, 0, up - .14, back);
      for (let k = 0, m = Math.floor(len / .66); k < m; k++) { const px = (k + .5) * .66 - len / 2; if (Math.abs((px + 60) % 9 - 4.5) < .5) continue; chairs.push(V(px, up + .14, back - .05)); if (rnd() > full) continue; spots[i < 2 ? 1 : 0].push({ p: V(px + (rnd() - .5) * .1, up + .30, back + .02) }); }
    }
    g.userData.spots = spots.flat(); const fans = spots.map((l, i) => l.length ? people(l, !!i) : null).filter(Boolean); set.crowd.push(...fans); g.add(...fans); const seats = new THREE.InstancedMesh(CHAIR, chairM, chairs.length), M = new THREE.Matrix4(), tint = new THREE.Color(); chairs.forEach((p, i) => { seats.setMatrixAt(i, M.makeTranslation(p)); seats.setColorAt(i, tint.set(pick([0x2f62a8, 0x2f62a8, 0x3a72ba, 0x274f8c]))); }); g.add(seats); const top = 1.7 + rows * .56;
    if (!roof) return;     // 奥は空を広く見せる
    const top_ = put(new THREE.BoxGeometry(len + 2, .4, 7), roofM, 0, top + 4.2, -rows * .82 + 1); top_.rotation.x = .12;
    for (let i = -2; i <= 2; i++) put(new THREE.BoxGeometry(.26, 5, .26), poleM, i * len / 5, top + 2, -rows * .82 - .6);
  }
  const CHAIR = mergeGeometries([new THREE.BoxGeometry(.5, .05, .4).translate(0, .16, .06), new THREE.BoxGeometry(.5, .42, .05).rotateX(-.12).translate(0, .38, -.17), new THREE.BoxGeometry(.08, .16, .3).translate(0, .07, .04)]), staffs = [];
  // 会場の大きさは3つ。0 下部大会（低い席に、客はまばら） 1 ツアー大会 2 4大大会（2階席まで満員）。初めて使うときに建てる
  const BUILD = [
    set => { stand(set, 26, 0, 19.5, Math.PI, 3, { full: .5 }); stand(set, 30, -11.5, 0, Math.PI / 2, 3, { full: .34, roof: false }); stand(set, 30, 11.5, 0, -Math.PI / 2, 3, { full: .34, roof: false }); stand(set, 26, 0, -28, 0, 3, { full: .3, roof: false }); banner(set, 5.4, 22.4); },
    set => { stand(set, 30, 0, 19.5, Math.PI, 13); stand(set, 42, -11.5, 0, Math.PI / 2, 10); stand(set, 42, 11.5, 0, -Math.PI / 2, 10); stand(set, 30, 0, -28, 0, 9); banner(set, 11, 30.6); tower(set); },
    set => { stand(set, 30, 0, 19.5, Math.PI, 12, { full: .99 }); stand(set, 36, 0, 28.6, Math.PI, 8, { base: 8.6, full: .98 }); for (const s of [-1, 1]) { stand(set, 42, s * 11.5, 0, -s * Math.PI / 2, 9, { full: .99, roof: false }); stand(set, 46, s * 18, 0, -s * Math.PI / 2, 6, { base: 7.2, full: .97 }); } stand(set, 30, 0, -28, 0, 9, { full: .98 }); banner(set, 17, 35.4); tower(set); },
    // 3〜8 は本拠地。古い町のコート・クラブ・自分のコート・直した町のコート。7 高校 8 アカデミー
    ...['town', 'club', 'own', 'fixed', 'school', 'academy'].map(kind => set => buildBase(kind, set, { add, box, paint })),
  ];
  const made = []; let venue = null, full = true;
  function size(k) { if (!made[k]) { seed = 5; const set = made[k] = { g: new THREE.Group(), boards: [], crowd: [], flags: [], leaves: [] }; scene.add(set.g); BUILD[k](set); } for (const set of made) if (set) set.g.visible = set === made[k]; venue = made[k]; seats(); }
  const seats = () => { for (const m of [...staffs, ...venue.crowd]) m.visible = full; };
  // 照明塔
  const lamp = new THREE.MeshBasicMaterial({ color: 0xfff6dc, fog: false });
  function tower(set) { for (const s of [-1, 1]) { set.g.add(add(new THREE.CylinderGeometry(.22, .34, 21, 8), poleM, s * 21, 10.5, 27)); const f = new THREE.Group(); f.position.set(s * 21, 21.4, 27); f.lookAt(0, 2, 0); set.g.add(f); f.add(new THREE.Mesh(new THREE.BoxGeometry(5, 2.6, .3), poleM)); for (let i = 0; i < 10; i++) { const m = new THREE.Mesh(new THREE.CircleGeometry(.36, 14), lamp); m.position.set((i % 5 - 2) * .92, i < 5 ? .6 : -.6, .17); f.add(m); } } }
  // 審判台とベンチ
  const from = scene.children.length, steel = cel(0x2b4b69); for (const x of [-.32, .32]) for (const z of [-.3, .3]) add(new THREE.CylinderGeometry(.03, .03, 1.9, 6), steel, -7.1 + x, .95, z); for (let i = 0; i < 4; i++) box(.05, .05, .6, steel, -6.78, .35 + i * .42, 0); box(.8, .08, .8, steel, -7.1, 1.9, 0, 1); box(.1, .8, .7, steel, -7.45, 2.3, 0, 1);
  const chair = scene.children.slice(from);
  // 主審・線審・ボールパーソン。係の人は動かない
  const NAVY = 0x24406e, KID = 0xf0b13a, fold = m => { staffs.push(m); scene.add(m); }, staff = (list, from) => fold(people(list.map(([x, y, z, turn, uniform]) => ({ p: V(x, y, z), turn, uniform })), true, from, from));
  staff([[-7.1, 1.98, 0, Math.PI / 2, NAVY]], 'sit'); staff([[7.35, .3, .5, -Math.PI / 2, KID], [-6.3, .3, 1.5, Math.PI / 2, KID]], 'kneel');
  staff([[-9.2, .3, 18.4, Math.PI, KID], [9.2, .3, 18.4, Math.PI, KID], [-6.6, .3, -17.6, 0, KID], [6.6, .3, -17.6, 0, KID], [-7.8, .3, 18.6, Math.PI, NAVY], [7.8, .3, 18.6, Math.PI, NAVY], [9.6, .3, L, -Math.PI / 2, NAVY], [9.6, .3, S, -Math.PI / 2, NAVY]], 'stand');
  // 奥のスタンドの上の旗
  function banner(set, y, z) { set.flags = [-15, -10, -5, 0, 5, 10, 15].map((x, i) => { x *= z < 25 ? .82 : 1; const f = add(new THREE.PlaneGeometry(2.2, 1.3, 8, 1).translate(1.1, 0, 0), cel([0x2f6fd6, 0xf0b13a, 0xffffff, 0xe4574a][i % 4], { rim: 0, side: THREE.DoubleSide }), x, y + 1.5, z); set.g.add(f); f.castShadow = false; const p = new THREE.Mesh(new THREE.CylinderGeometry(.05, .05, 4.4, 6), poleM); p.position.y = -1.5; f.add(p); f.userData.p0 = f.geometry.attributes.position.array.slice(); return f; }); }
  for (const z of [-3.6, 3.6]) { box(.5, .08, 1.9, 0xffffff, -8.4, .46, z, 1); box(.08, .5, 1.9, 0xffffff, -8.65, .74, z, 1); for (const k of [-.7, .7]) box(.42, .42, .06, steel, -8.4, .22, z + k); }

  // 雲
  const cloud = paint(512, 256, (c, w, h) => { // 小さな丸を重ねてもこもこにし、下は溶かす
    const dots = Array.from({ length: 150 }, () => { const x = 60 + rnd() * 390, k = Math.sin((x - 60) / 390 * Math.PI) * (.65 + .35 * Math.sin(x * .035 + 1)); return [x, 196 - k * 130 * Math.sqrt(rnd()), 9 + rnd() * 22 * (.35 + k)]; });
    for (const [col, dx, dy, s] of [['#dfb9bd', -5, 12, 1.06], ['#ffd9b8', 0, 3, 1], ['#fff8ee', 6, -5, .84]]) { c.fillStyle = col; for (const [x, y, r] of dots) { c.beginPath(); c.arc(x + dx, y + dy, r * s, 0, 7); c.fill(); } }
    c.globalCompositeOperation = 'destination-out'; const g = c.createLinearGradient(0, 130, 0, 225); g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, '#000'); c.fillStyle = g; c.fillRect(0, 130, w, 126); c.globalCompositeOperation = 'source-over'; });
  const clouds = [[-46, 34, 120, 62], [34, 46, 130, 74], [6, 26, 140, 50], [-80, 52, 90, 60]].map(([x, y, z, s]) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(s, s / 2), new THREE.MeshBasicMaterial({ map: cloud, transparent: true, fog: false, depthWrite: false, opacity: .92 })); m.position.set(x, y, z); m.lookAt(0, 5, 0); m.renderOrder = -8; scene.add(m); return m; });

  // warm は、名前を呼んでくれる町の客。ずっと少し立っている
  let cheer = 0, warm = 0, held = 0, flap = 1;
  // 夜。星と、照明のにじみ
  const stars = new THREE.Points(new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(Array.from({ length: 260 }, () => { const a = rnd() * 6.283, h = .12 + rnd() * .8; return [Math.cos(a) * 160 * Math.cos(h), 160 * Math.sin(h), Math.sin(a) * 160 * Math.cos(h)]; }).flat(), 3)), new THREE.PointsMaterial({ color: 0xdfe8ff, size: 2.2, sizeAttenuation: false, fog: false, transparent: true, opacity: .8 })); scene.add(stars);
  const haloT = paint(128, 128, c => { const g = c.createRadialGradient(64, 64, 2, 64, 64, 64); g.addColorStop(0, 'rgba(255,250,232,.95)'); g.addColorStop(.18, 'rgba(236,242,255,.4)'); g.addColorStop(1, 'rgba(160,190,255,0)'); c.fillStyle = g; c.fillRect(0, 0, 128, 128); });
  const halos = [-21, 21].map(x => { const m = new THREE.Sprite(new THREE.SpriteMaterial({ map: haloT, blending: THREE.AdditiveBlending, depthWrite: false, fog: false, transparent: true })); m.position.set(x, 21.4, 26.4); m.scale.setScalar(19); scene.add(m); return m; });
  // 雨。2段ぶんを積んで、1段ずつ落とす。コートには覆い、客席には傘
  let storm = null; const FALL = 13;
  function rain(on) {
    if (on && !storm) {
      storm = new THREE.Group(); scene.add(storm); const a = []; for (let i = 0; i < 620; i++) { const x = rnd() * 30 - 15, y = rnd() * FALL, z = rnd() * 44 - 25, l = .5 + rnd() * .5; for (const u of [0, FALL]) a.push(x, y + u, z, x + l * .08, y + u + l, z); }
      const drops = storm.drops = new THREE.LineSegments(new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(a, 3)), new THREE.LineBasicMaterial({ color: 0xe8f1f8, transparent: true, opacity: .5, fog: false })); drops.frustumCulled = false; storm.add(drops);
      const sheet = paint(512, 1024, (c, w, h) => { c.fillStyle = '#3d7288'; c.fillRect(0, 0, w, h); for (let i = 0; i <= 6; i++) { c.fillStyle = i % 2 ? 'rgba(255,255,255,.10)' : 'rgba(10,30,50,.12)'; c.fillRect(0, i * h / 6 - 5, w, 10); } for (let i = 0; i < 46; i++) { c.fillStyle = `rgba(220,238,246,${.1 + rnd() * .16})`; c.beginPath(); c.ellipse(rnd() * w, rnd() * h, 14 + rnd() * 46, 5 + rnd() * 13, 0, 0, 7); c.fill(); } });
      for (const s of [-1, 1]) { const m = new THREE.Mesh(new THREE.PlaneGeometry(14.4, 14.6).rotateX(-Math.PI / 2), cel(0xffffff, { map: sheet, rim: 0 })); m.position.set(0, .035, s * 7.9); storm.add(m); const r = new THREE.Mesh(new THREE.CylinderGeometry(.2, .2, 14.6, 14).rotateZ(Math.PI / 2), cel(0x2c5a70)); r.position.set(0, .2, s * 15.3); r.castShadow = true; r.add(new THREE.Mesh(r.geometry, ink(1))); storm.add(r); }
    }
    if (storm) storm.visible = on;
    for (const g of venue.g.children) { const l = g.userData.spots; if (!l) continue; if (on && !g.userData.tops) { const few = l.filter((_, i) => (i * 7) % 5 < 2), m = g.userData.tops = new THREE.InstancedMesh(new THREE.ConeGeometry(.56, .24, 8), cel(0xffffff, { rim: .2 }), few.length), M = new THREE.Matrix4(), t = new THREE.Color(); few.forEach((o, i) => { m.setMatrixAt(i, M.makeTranslation(o.p.x, o.p.y + 1.04 + rnd() * .14, o.p.z + .05)); m.setColorAt(i, t.set(pick([0xe4574a, 0xf0b13a, 0x2f6fd6, 0xf4f7fa, 0x24406e, 0x5fae56, 0xd98a86]))); }); g.add(m); } if (g.userData.tops) g.userData.tops.visible = on; }
  }
  const dress = (surface, { land: name = '', size: k = 1, title = NEXT, fans = false, season = '', eve = false, night = false, wet = false, tone = null } = {}) => {
    const s = { ...LANDS[name], ...SEASONS[season], ...(eve ? EVE : null), ...(night ? NIGHT : null), ...(wet ? RAIN : null), ...tone }, u = sky.material.uniforms, look = { 3: 'old', 5: 'own' }[k] ?? surface, l = LOOK[look]; drawGround(look); size(k); land.dress(name, k, s.leaf); land.tint(s.far ?? 0xffffff); stars.visible = night; for (const m of halos) m.visible = night && k > 0 && k < 3; rain(wet); CROWD.uniforms.uFar.value = night ? 52 : 95; scene.fog.near = night ? 20 : 30; scene.fog.far = night ? 78 : 120; if (k > 2) skirt.material.color.set(LANDS[name].ground); else skirt.material.color.set(l.out); for (const m of chair) m.visible = k !== 3 && k !== 6; for (const m of venue.leaves) m.material.color.set(s.leaf); warm = fans ? .42 : 0; held = 0; flap = s.flap;
    if (title !== named) { letter(named = title)(panel.image.getContext('2d'), 2048, 128); } for (const set of made) for (const m of set?.boards ?? []) { if (m.userData.named !== named) { m.map.needsUpdate = true; m.userData.named = named; } m.color.set(l.wall).multiplyScalar(4.2); } wall.color.set(l.wall);
    DIR.set(...s.dir).normalize(); sun.position.copy(DIR).multiplyScalar(34);
    u.a.value.set(s.top); u.b.value.set(s.mid); u.c.value.set(s.low); u.glow.value = s.glow; CROWD.uniforms.uDusk.value = LIGHT.uDusk.value = s.dusk; for (const f of venue.flags) f.visible = flap > 0; LIGHT.uLit.value.setRGB(...s.lit); LIGHT.uShade.value.setRGB(...s.shade); LIGHT.uRim.value.setRGB(...s.rim); scene.fog.color.set(s.haze); CROWD.uniforms.uHaze.value.set(s.haze); clouds.forEach(m => { m.visible = s.cloud > 0; m.material.opacity = s.cloud; });
  };
  size(1);
  return { dress, front: () => { DIR.set(6.5, 9, -9.5).normalize(); sun.position.copy(DIR).multiplyScalar(34); }, sky: () => [sky, stars, ...clouds, ...land.back], hold: v => { held = v; }, crowd: on => { full = on; seats(); }, cheer: v => { cheer = Math.max(cheer, v); }, update(t, dt) { cheer = Math.max(warm, held, cheer - dt * .22); if (storm?.visible) storm.drops.position.y = -((t * 15) % FALL); land.update(t, dt); CROWD.uniforms.uT.value = t; for (const [k, f] of venue.flags.entries()) { const a = f.geometry.attributes.position; for (let i = 0; i < a.count; i++) a.setZ(i, Math.sin(f.userData.p0[i * 3] * 3 - t * 5 * flap + k) * .16 * f.userData.p0[i * 3]); a.needsUpdate = true; } CROWD.uniforms.uCheer.value += (cheer - CROWD.uniforms.uCheer.value) * Math.min(1, dt * 7); clouds.forEach((m, i) => { m.position.x += dt * flap * (.12 + i * .03); }); } };
}

// ── 土ぼこり・打った瞬間の光 ──
const soft = paint(64, 64, (c) => { const g = c.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(.5, 'rgba(255,255,255,.55)'); g.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = g; c.fillRect(0, 0, 64, 64); });
const star = paint(256, 256, (c) => { c.translate(128, 128); for (let i = 0; i < 14; i++) { c.rotate(Math.PI * 2 / 14); const l = i % 2 ? 122 : 74; c.fillStyle = i % 2 ? '#fff' : '#ffe27a'; c.beginPath(); c.moveTo(-9, 0); c.lineTo(0, -l); c.lineTo(9, 0); c.fill(); } const g = c.createRadialGradient(0, 0, 0, 0, 0, 46); g.addColorStop(0, '#fff'); g.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = g; c.fillRect(-46, -46, 92, 92); });
export class Fx {
  constructor(scene) {
    this.dust = 0xffffff; this.i = 0;
    this.p = Array.from({ length: 70 }, () => { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: soft, transparent: true, depthWrite: false })); s.visible = false; scene.add(s); return { s, v: V(0, 0, 0), k: 1 }; });
    // 地面に残る跡と、飛び散る汗
    this.marks = Array.from({ length: 40 }, () => { const m = new THREE.Mesh(new THREE.CircleGeometry(1, 20), new THREE.MeshBasicMaterial({ transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 })); m.rotation.x = -Math.PI / 2; m.visible = false; scene.add(m); return m; }); this.mi = 0;
    this.star = new THREE.Sprite(new THREE.SpriteMaterial({ map: star, transparent: true, depthWrite: false, depthTest: false })); this.star.visible = false; scene.add(this.star); this.sk = 1;
  }
  puff(at, n = 8, size = .16, push = null) {
    for (let i = 0; i < n; i++) { const p = this.p[this.i = (this.i + 1) % this.p.length], a = Math.random() * 6.283, r = Math.random(); p.s.position.copy(at).setY(.04); p.v.set(Math.cos(a) * r, .5 + Math.random() * .9, Math.sin(a) * r).multiplyScalar(.8); if (push) p.v.addScaledVector(push, .5 + Math.random() * .5); p.k = 0; p.life = .45 + Math.random() * .4; p.size = size * (.6 + Math.random()); p.drop = false; p.s.material.color.set(this.dust); p.s.visible = true; }
  }
  // 球は点、滑った足は長い筋で残る
  mark(at, dir, len = 1, w = .055) { const m = this.marks[this.mi = (this.mi + 1) % this.marks.length], s = this.scar; m.position.set(at.x, .006 + this.mi * .0001, at.z); m.rotation.z = Math.atan2(dir.x, dir.z); m.scale.set(w, w * len, 1); m.material.color.set(s.color); m.material.opacity = s.opacity; m.visible = true; }
  wipe() { for (const m of this.marks) m.visible = false; }
  sweat(at, n = 9) { for (let i = 0; i < n; i++) { const p = this.p[this.i = (this.i + 1) % this.p.length], a = Math.random() * 6.283; p.s.position.copy(at); p.v.set(Math.cos(a) * 1.3, .6 + Math.random() * 1.6, Math.sin(a) * 1.3); p.k = 0; p.life = .5; p.size = .012 + Math.random() * .016; p.drop = true; p.s.material.color.set(0xf4fbff); p.s.visible = true; } }
  spark(at, size = 1) { this.star.position.copy(at); this.star.visible = true; this.star.material.rotation = Math.random() * 6; this.size = size; this.sk = 0; }
  update(dt, real) {
    for (const p of this.p) { if (!p.s.visible) continue; p.k += dt / p.life; if (p.k >= 1) { p.s.visible = false; continue; } p.v.y -= dt * (p.drop ? 7 : 1.6); if (!p.drop) p.v.multiplyScalar(Math.exp(-dt * 2.4)); p.s.position.addScaledVector(p.v, dt); const z = p.drop ? p.size : p.size * (.6 + p.k * 1.8); p.s.scale.setScalar(z); p.s.position.y = Math.max(z * .5, p.s.position.y); p.s.material.opacity = p.drop ? .95 : .34 * (1 - p.k) ** 1.4; }
    if (this.star.visible) { this.sk += real * 6.5; if (this.sk >= 1) this.star.visible = false; else { this.star.scale.setScalar(this.size * (.5 + .9 * Math.sqrt(this.sk))); this.star.material.opacity = 1 - this.sk ** 2; } }
  }
}

// 球と尾。通り道は「打つ→弾む→相手のラケット」の2つの弧
const SEG = 30;
export class Ball {
  constructor(scene, fx) {
    this.fx = fx; this.m = new THREE.Group(); const g = new THREE.SphereGeometry(.058, 20, 14); this.b = new THREE.Mesh(g, cel(0xe6f23a, { rim: .3 })); this.b.castShadow = true; this.m.add(this.b, new THREE.Mesh(g, ink(1))); scene.add(this.m);
    // 縫い目
    this.b.add(new THREE.Mesh(new THREE.TubeGeometry(new (class extends THREE.Curve { getPoint(t) { const a = t * Math.PI * 2, k = .44; return V(Math.cos(a) * (1 - k) + Math.cos(3 * a) * k, Math.sin(a) * (1 - k) - Math.sin(3 * a) * k, 2 * Math.sqrt(k * (1 - k)) * Math.sin(2 * a)).normalize().multiplyScalar(.0585); } })(), 60, .0035, 5, true), new THREE.MeshBasicMaterial({ color: 0xffffff })));
    // 尾。いつもこちらを向く帯
    this.rg = new THREE.BufferGeometry(); this.rp = new Float32Array(SEG * 6); const u = new Float32Array(SEG * 2), idx = []; for (let i = 0; i < SEG; i++) { u[i * 2] = u[i * 2 + 1] = 1 - i / (SEG - 1); if (i) idx.push(i * 2 - 2, i * 2 - 1, i * 2, i * 2 - 1, i * 2 + 1, i * 2); }
    this.rg.setAttribute('position', new THREE.BufferAttribute(this.rp, 3)); this.rg.setAttribute('u', new THREE.BufferAttribute(u, 1)); this.rg.setIndex(idx);
    this.ribbon = new THREE.Mesh(this.rg, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, uniforms: { a: { value: new THREE.Color() }, b: { value: new THREE.Color() } }, vertexShader: 'attribute float u; varying float k; void main() { k = u; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }', fragmentShader: `varying float k; uniform vec3 a, b; void main() { gl_FragColor = vec4(mix(b, a, k), k * k * .85);
      #include <colorspace_fragment>
    }` })); this.ribbon.frustumCulled = false; scene.add(this.ribbon);
    this.shade = new THREE.Mesh(new THREE.CircleGeometry(.075, 18), new THREE.MeshBasicMaterial({ color: 0x0b1838, transparent: true, opacity: .45, depthWrite: false })); this.shade.rotation.x = -Math.PI / 2; scene.add(this.shade);
    this.ring = new THREE.Mesh(new THREE.RingGeometry(.8, 1, 32), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, depthWrite: false })); this.ring.rotation.x = -Math.PI / 2; this.ring.visible = false; scene.add(this.ring); this.rk = 1;
    this.hot = 0; this.path = null; this.eye = V(0, 4, -20); this.onBounce = null; this.hide();
  }
  // a から b で弾み（h は途中の一番高い所の上乗せ）、c へ。air なら b で弾ませない
  fly(t0, a, b, t1, c, t2, h1, h2 = .55, air = false) { this.path = { t0, a, b, t1, c, t2, h1, h2, air }; this.bounced = false; this.m.visible = this.shade.visible = true; }
  at(t) {
    const p = this.path, arc = (a, b, u, h) => a.clone().lerp(b, u).setY(a.y + (b.y - a.y) * u + 4 * h * u * (1 - u));
    if (t < p.t1) return arc(p.a, p.b, Math.max(0, (t - p.t0) / (p.t1 - p.t0)), p.h1);
    return arc(p.b, p.c, Math.min(1.6, (t - p.t1) / (p.t2 - p.t1)), p.h2);
  }
  hold(v) { this.path = null; this.m.visible = this.shade.visible = true; this.m.position.copy(v); }
  hide() { this.path = null; this.m.visible = this.shade.visible = this.ribbon.visible = false; }
  update(t, dt) {
    if (this.path) {
      const p = this.at(t); p.y = Math.max(.058, p.y); this.m.position.copy(p); this.b.rotation.x += dt * 26; this.b.rotation.z += dt * 7;
      if (!this.bounced && t >= this.path.t1) { this.bounced = true; if (!this.path.air) { const q = this.path.b; this.fx.puff(q, 9, .13, this.path.c.clone().sub(q).setY(0).normalize().multiplyScalar(1.4)); this.fx.mark(q, this.path.c.clone().sub(q), 1.7); this.ring.position.set(q.x, .014, q.z); this.ring.visible = true; this.rk = 0; this.onBounce?.(); } }
      // 帯を目の向きに対して横へ広げる
      const span = this.hot ? .30 : .20, w0 = this.hot ? .085 : .05; let prev = null;
      for (let i = 0; i < SEG; i++) { const q = this.at(Math.max(this.path.t0, t - span * i / (SEG - 1))); q.y = Math.max(.058, q.y); const d = prev ? prev.clone().sub(q) : p.clone().sub(this.at(Math.max(this.path.t0, t - .01))); prev = q; const s = d.cross(this.eye.clone().sub(q)).normalize().multiplyScalar(w0 * (1 - i / SEG)); this.rp.set([q.x + s.x, q.y + s.y, q.z + s.z, q.x - s.x, q.y - s.y, q.z - s.z], i * 6); }
      this.rg.attributes.position.needsUpdate = true; this.ribbon.visible = t > this.path.t0 + .01; const u = this.ribbon.material.uniforms; u.a.value.set(this.hot ? 0xfff2b0 : 0xf8ffb0); u.b.value.set(this.hot ? 0xff7a1a : 0xe8f04a);
    } else this.ribbon.visible = false;
    this.shade.position.set(this.m.position.x, .012, this.m.position.z); this.shade.scale.setScalar(1 + this.m.position.y * .25);
    if (this.ring.visible) { this.rk += dt * 3; if (this.rk >= 1) this.ring.visible = false; else { this.ring.scale.setScalar(.1 + this.rk * .42); this.ring.material.opacity = .8 * (1 - this.rk); } }
  }
}

// 狙いを見せる弧と着地の輪
export class Aim {
  constructor(scene) {
    this.g = new THREE.Group(); scene.add(this.g); this.g.visible = false; const mat = o => new THREE.MeshBasicMaterial({ color: 0xffe14d, transparent: true, opacity: o, depthWrite: false });
    this.dots = Array.from({ length: 26 }, () => { const m = new THREE.Mesh(new THREE.SphereGeometry(.055, 8, 6), mat(.95)); this.g.add(m); return m; });
    this.ring = new THREE.Mesh(new THREE.RingGeometry(.66, .78, 48), mat(1)); this.fill = new THREE.Mesh(new THREE.CircleGeometry(.66, 40), mat(.28)); this.wave = new THREE.Mesh(new THREE.RingGeometry(.74, .78, 48), mat(1));
    for (const m of [this.ring, this.fill, this.wave]) { m.rotation.x = -Math.PI / 2; this.g.add(m); }
  }
  show(a, b, h) { this.a = a.clone(); this.b = b.clone(); this.h = h; this.g.visible = true; }
  hide() { this.g.visible = false; }
  update(t) {
    if (!this.g.visible) return;
    this.dots.forEach((m, i) => { const u = (i + (t * 3) % 1) / this.dots.length; m.position.copy(this.a).lerp(this.b, u); m.position.y = this.a.y + (.05 - this.a.y) * u + 4 * this.h * u * (1 - u); m.scale.setScalar(.6 + .7 * u); });
    for (const m of [this.ring, this.fill, this.wave]) m.position.set(this.b.x, .02, this.b.z); const k = (t * .9) % 1; this.wave.scale.setScalar(1 + k * .9); this.wave.material.opacity = 1 - k;
  }
}
