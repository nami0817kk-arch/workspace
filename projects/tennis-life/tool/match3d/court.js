// コート・観客・空・球・土ぼこり。手前が -z（自分）、奥が +z（相手）。長さは m、線の位置は実際のコートと同じ。
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { cel, ink, LIGHT } from './look.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
export const W = 4.115, D = 4.115 + 1.37, L = 11.885, S = 6.4;

function paint(w, h, f) { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; }
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const pick = a => a[Math.floor(rnd() * a.length)];

// ── 客。1人は体・頭・髪・腕の簡単な形で、同じ形を並べて描く ──
const FAN = (() => {
  const part = (g, k) => { const n = g.attributes.position.count; g.deleteAttribute('uv'); g.setAttribute('part', new THREE.BufferAttribute(new Float32Array(n).fill(k), 1)); return g.index ? g.toNonIndexed() : g; };
  const arm = s => part(new THREE.CylinderGeometry(.05, .04, .34, 4, 1, true).rotateX(-.75).rotateZ(-s * .25).translate(s * .16, .40, .15), 3);
  return mergeGeometries([part(new THREE.CylinderGeometry(.115, .2, .56, 7, 1).scale(1, 1, .68).translate(0, .36, 0), 0), part(new THREE.SphereGeometry(.125, 7, 5).translate(0, .78, .01), 1), part(new THREE.SphereGeometry(.142, 7, 3, 0, 6.3, 0, 1.75).rotateX(-.35).translate(0, .8, -.012), 2), arm(-1), arm(1)]);
})();
const FANMAT = new THREE.ShaderMaterial({
  uniforms: { ...LIGHT, uT: { value: 0 }, uCheer: { value: 0 }, uDir: { value: V(0, 1, 0) }, uHaze: { value: new THREE.Color() }, uFar: { value: 90 } },
  vertexShader: `attribute float part, seat; attribute vec3 cShirt, cSkin, cHair; uniform float uT, uCheer, uFar; uniform vec3 uDir; varying vec3 vC; varying float vL, vF;
    void main() { vec3 p = position; float k = fract(seat * 7.13), up = smoothstep(k * .8, k * .8 + .25, uCheer);
      if (part > 2.5) { p.y = mix(p.y, 1.22 - p.y, up); p.x *= 1. + up * .5; p.z -= up * .12; }; p.x += sin(uT * (1.1 + k) + seat) * .02 * p.y; p.y += abs(sin(uT * (7. + k * 3.) + seat)) * .16 * up;
      vC = part < .5 ? cShirt : part < 1.5 ? cSkin : part < 2.5 ? cHair : cSkin; vec4 w = modelMatrix * instanceMatrix * vec4(p, 1.);
      vL = smoothstep(-.05, .15, dot(normalize(mat3(modelMatrix) * mat3(instanceMatrix) * normal), uDir)); vec4 v = viewMatrix * w; vF = clamp(-v.z / uFar, 0., 1.); gl_Position = projectionMatrix * v; }`,
  fragmentShader: `uniform vec3 uLit, uShade, uHaze; varying vec3 vC; varying float vL, vF; void main() { vec3 c = mix(vC, vec3(dot(vC, vec3(.33))), .28) * .92; gl_FragColor = vec4(mix(mix(c * uShade, c * uLit, vL), uHaze, .10 + vF * .55), 1.);
    #include <colorspace_fragment>
  }`,
});
const SHIRTS = [0xf6f2e8, 0xe4574a, 0xf3b63f, 0x4f8fd0, 0xe9e4dc, 0x3f5b86, 0xf08a5d, 0xffffff, 0x7fb069, 0xd9a5b3, 0x8a93a6], SKINS = [0xf6cfae, 0xe8b48c, 0xb97a52, 0xf9dcc2, 0x7d5138], HAIRS = [0x2a2024, 0x4b3328, 0x23232b, 0x8a5c34, 0xc9a25e];
function fans(places) {
  const m = new THREE.InstancedMesh(FAN.clone(), FANMAT, places.length), M = new THREE.Matrix4(), c = new THREE.Color(), put = (n, list) => { const a = new Float32Array(places.length * 3); places.forEach((_, i) => c.set(pick(list)).toArray(a, i * 3)); m.geometry.setAttribute(n, new THREE.InstancedBufferAttribute(a, 3)); };
  places.forEach((p, i) => { const s = .92 + rnd() * .16; m.setMatrixAt(i, M.makeRotationY((rnd() - .5) * .5).scale(V(s, s, s)).setPosition(p)); });
  put('cShirt', SHIRTS); put('cSkin', SKINS); put('cHair', HAIRS); m.geometry.setAttribute('seat', new THREE.InstancedBufferAttribute(new Float32Array(places.map(() => rnd() * 50)), 1)); m.computeBoundingSphere(); return m;
}

// ── 土地と天気 ──
const LOOK = { hard: { court: '#3a86c8', out: '#2a5f98', wall: 0x1c4470 }, clay: { court: '#cf6b3c', out: '#b85a30', wall: 0x23513f }, grass: { court: '#6fae4a', out: '#4f9139', wall: 0x20503a } };
const SKY = { dusk: { top: 0x4a7ec6, mid: 0xa9cfe6, low: 0xffdcae, lit: [1.07, 1.0, .9], shade: [.68, .63, .84], rim: [1, .74, .42], haze: 0xf2d9c0 }, hall: { top: 0x141b30, mid: 0x1b2440, low: 0x2a3352, lit: [1.0, 1.02, 1.05], shade: [.50, .52, .74], rim: [.65, .8, 1], haze: 0x27304c } };

export function buildCourt(scene) {
  const DIR = V(15, 10.5, -5).normalize(), sun = new THREE.DirectionalLight(0xffffff, 3); FANMAT.uniforms.uDir.value = DIR; LIGHT.uSun.value = 3;
  sun.position.copy(DIR).multiplyScalar(34); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); Object.assign(sun.shadow.camera, { left: -17, right: 17, top: 10, bottom: -10, near: 4, far: 62 }); sun.shadow.bias = -.0004; sun.shadow.normalBias = .02; scene.add(sun);
  scene.fog = new THREE.Fog(0xffffff, 30, 120);
  // 空。上から地平へ3色、日の近くは明るい
  const sky = new THREE.Mesh(new THREE.SphereGeometry(180, 24, 16), new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, fog: false, uniforms: { a: { value: new THREE.Color() }, b: { value: new THREE.Color() }, c: { value: new THREE.Color() }, glow: { value: 1 }, d: { value: V(.35, .3, .9).normalize() } },
    vertexShader: 'varying vec3 p; void main() { p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: `uniform vec3 a, b, c, d; uniform float glow; varying vec3 p; void main() { vec3 n = normalize(p); float h = n.y; vec3 k = mix(c, b, smoothstep(.02, .24, h)); k = mix(k, a, smoothstep(.2, .7, h)); float s = max(dot(n, d), 0.); k += glow * vec3(1., .72, .4) * (pow(s, 14.) * .38 + pow(s, 260.) * .8); gl_FragColor = vec4(k, 1.);
      #include <colorspace_fragment>
    }` })); sky.renderOrder = -9; scene.add(sky);

  // 地面。色むら・刷毛目・こすれ跡まで1枚に描く
  const GW = 26, GH = 46, ground = document.createElement('canvas'); ground.width = 1536; ground.height = 2718; const gt = new THREE.CanvasTexture(ground); gt.colorSpace = THREE.SRGBColorSpace; gt.anisotropy = 16;
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(GW, GH), cel(0xffffff, { map: gt, rim: 0 })); floor.rotation.x = -Math.PI / 2; floor.receiveShadow = true; scene.add(floor);
  const skirt = new THREE.Mesh(new THREE.PlaneGeometry(90, 110), cel(0xffffff, { rim: 0 })); skirt.rotation.x = -Math.PI / 2; skirt.position.y = -.03; scene.add(skirt);
  function drawGround(surface) {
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
    // 白線。ところどころかすれる
    c.fillStyle = '#fdfdf8'; const line = (x, z, lw, lh) => c.fillRect(X(x) - lw * k / 2, Y(z) - lh * k / 2, lw * k, lh * k);
    for (const s of [-1, 1]) { line(s * W, 0, .075, L * 2); line(s * D, 0, .075, L * 2); line(0, s * L, D * 2 + .075, .13); line(0, s * S, W * 2, .075); line(0, s * (L - .13), .075, .3); } line(0, 0, .075, S * 2);
    for (let i = 0; i < 700; i++) { const v = rnd() < .5, x = v ? pick([-W, W, -D, D]) : (rnd() - .5) * D * 2, z = v ? (rnd() - .5) * L * 2 : pick([-L, L, S, -S]); c.fillStyle = court; c.globalAlpha = .25 + rnd() * .3; c.fillRect(X(x) - 3 + rnd() * 6, Y(z) - 3 + rnd() * 6, 1 + rnd() * 2, 1 + rnd() * 2); } c.globalAlpha = 1;
    gt.needsUpdate = true; skirt.material.color.set(out);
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
  const wall = cel(0x1c4470, { rim: 0 }), white = cel(0xf4f7fa, { rim: 0 }), seatA = cel(0x8fa6bc, { rim: 0 }), seatB = cel(0x7d96ae, { rim: 0 }), roofM = cel(0xeef2f6, { rim: 0 }), poleM = cel(0xc4d2de, { rim: 0 });
  const panel = paint(1024, 64, (c, w, h) => { c.fillStyle = '#fff'; c.fillRect(0, 0, w, h); for (let i = 0; i < 4; i++) { const x = i * 256; c.fillStyle = 'rgba(0,0,0,.35)'; c.beginPath(); c.moveTo(x + 34, h); c.lineTo(x + 66, 0); c.lineTo(x + 78, 0); c.lineTo(x + 46, h); c.fill(); c.beginPath(); c.moveTo(x + 58, h); c.lineTo(x + 90, 0); c.lineTo(x + 94, 0); c.lineTo(x + 62, h); c.fill(); c.beginPath(); c.arc(x + 170, h / 2, 15, 0, 7); c.fill(); } }); panel.wrapS = THREE.RepeatWrapping;
  function stand(len, x, z, ry, rows) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; scene.add(g); const put = (geo, mat, px, py, pz) => { const m = new THREE.Mesh(geo, mat); m.position.set(px, py, pz); m.receiveShadow = true; g.add(m); return m; };
    const pt = panel.clone(); pt.repeat.x = len / 12; pt.needsUpdate = true; const pm = cel(0x1c4470, { map: pt, rim: 0 }); boards.push(pm); put(new THREE.PlaneGeometry(len, 1.15), pm, 0, .575, .01); put(new THREE.PlaneGeometry(len, 1.7), wall, 0, .85, 0); put(new THREE.BoxGeometry(len, .1, .3), white, 0, 1.74, 0);
    const spots = [];
    for (let i = 0; i < rows; i++) {
      const up = 1.7 + i * .56, back = -.55 - i * .82; put(new THREE.BoxGeometry(len, .56, .84), i % 2 ? seatA : seatB, 0, up - .14, back);
      for (let k = 0, m = Math.floor(len / .66); k < m; k++) { const px = (k + .5 + (rnd() - .5) * .25) * .66 - len / 2; if (rnd() < .1 || Math.abs((px + 60) % 9 - 4.5) < .5) continue; spots.push(V(px, up - .04, back + .12)); }
    }
    g.add(fans(spots)); const top = 1.7 + rows * .56;
    if (!x && z > 0) return;     // 奥は空を広く見せる
    const roof = put(new THREE.BoxGeometry(len + 2, .4, 7), roofM, 0, top + 4.2, -rows * .82 + 1); roof.rotation.x = .12;
    for (let i = -2; i <= 2; i++) put(new THREE.BoxGeometry(.26, 5, .26), poleM, i * len / 5, top + 2, -rows * .82 - .6);
  }
  const boards = []; seed = 5;
  stand(30, 0, 19.5, Math.PI, 13); stand(42, -11.5, 0, Math.PI / 2, 10); stand(42, 11.5, 0, -Math.PI / 2, 10); stand(30, 0, -28, 0, 9);
  // 照明塔
  const lamp = new THREE.MeshBasicMaterial({ color: 0xfff6dc, fog: false });
  for (const s of [-1, 1]) { add(new THREE.CylinderGeometry(.22, .34, 21, 8), poleM, s * 21, 10.5, 27); const f = new THREE.Group(); f.position.set(s * 21, 21.4, 27); f.lookAt(0, 2, 0); scene.add(f); f.add(new THREE.Mesh(new THREE.BoxGeometry(5, 2.6, .3), poleM)); for (let i = 0; i < 10; i++) { const m = new THREE.Mesh(new THREE.CircleGeometry(.36, 14), lamp); m.position.set((i % 5 - 2) * .92, i < 5 ? .6 : -.6, .17); f.add(m); } }
  // 審判台とベンチ
  const steel = cel(0x2b4b69); for (const x of [-.32, .32]) for (const z of [-.3, .3]) add(new THREE.CylinderGeometry(.03, .03, 1.9, 6), steel, -7.1 + x, .95, z); for (let i = 0; i < 4; i++) box(.05, .05, .6, steel, -6.78, .35 + i * .42, 0); box(.8, .08, .8, steel, -7.1, 1.9, 0, 1); box(.1, .8, .7, steel, -7.45, 2.3, 0, 1);
  const ump = fans([V(0, 0, 0)]); ump.position.set(-7.1, 1.95, 0); ump.rotation.y = Math.PI / 2; ump.scale.setScalar(1.1); scene.add(ump);
  for (const z of [-3.6, 3.6]) { box(.5, .08, 1.9, 0xffffff, -8.4, .46, z, 1); box(.08, .5, 1.9, 0xffffff, -8.65, .74, z, 1); for (const k of [-.7, .7]) box(.42, .42, .06, steel, -8.4, .22, z + k); }

  // 雲
  const cloud = paint(512, 256, (c, w, h) => { // 小さな丸を重ねてもこもこにし、下は溶かす
    const dots = Array.from({ length: 150 }, () => { const x = 60 + rnd() * 390, k = Math.sin((x - 60) / 390 * Math.PI) * (.65 + .35 * Math.sin(x * .035 + 1)); return [x, 196 - k * 130 * Math.sqrt(rnd()), 9 + rnd() * 22 * (.35 + k)]; });
    for (const [col, dx, dy, s] of [['#dfb9bd', -5, 12, 1.06], ['#ffd9b8', 0, 3, 1], ['#fff8ee', 6, -5, .84]]) { c.fillStyle = col; for (const [x, y, r] of dots) { c.beginPath(); c.arc(x + dx, y + dy, r * s, 0, 7); c.fill(); } }
    c.globalCompositeOperation = 'destination-out'; const g = c.createLinearGradient(0, 130, 0, 225); g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, '#000'); c.fillStyle = g; c.fillRect(0, 130, w, 126); c.globalCompositeOperation = 'source-over'; });
  const clouds = [[-46, 34, 120, 62], [34, 46, 130, 74], [6, 26, 140, 50], [-80, 52, 90, 60]].map(([x, y, z, s]) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(s, s / 2), new THREE.MeshBasicMaterial({ map: cloud, transparent: true, fog: false, depthWrite: false, opacity: .92 })); m.position.set(x, y, z); m.lookAt(0, 5, 0); scene.add(m); return m; });

  let cheer = 0;
  const dress = (surface, indoor) => {
    const s = SKY[indoor ? 'hall' : 'dusk'], u = sky.material.uniforms, l = LOOK[surface]; drawGround(surface); wall.color.set(l.wall); boards.forEach(m => m.color.set(l.wall).multiplyScalar(1.9));
    u.a.value.set(s.top); u.b.value.set(s.mid); u.c.value.set(s.low); u.glow.value = indoor ? 0 : 1; LIGHT.uLit.value.setRGB(...s.lit); LIGHT.uShade.value.setRGB(...s.shade); LIGHT.uRim.value.setRGB(...s.rim); scene.fog.color.set(s.haze); FANMAT.uniforms.uHaze.value.set(s.haze); clouds.forEach(m => { m.visible = !indoor; });
  };
  return { dress, cheer: v => { cheer = Math.max(cheer, v); }, update(t, dt) { cheer = Math.max(0, cheer - dt * .22); FANMAT.uniforms.uT.value = t; FANMAT.uniforms.uCheer.value += (cheer - FANMAT.uniforms.uCheer.value) * Math.min(1, dt * 7); clouds.forEach((m, i) => { m.position.x += dt * (.12 + i * .03); }); } };
}

// ── 土ぼこり・打った瞬間の光 ──
const soft = paint(64, 64, (c) => { const g = c.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(.5, 'rgba(255,255,255,.55)'); g.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = g; c.fillRect(0, 0, 64, 64); });
const star = paint(256, 256, (c) => { c.translate(128, 128); for (let i = 0; i < 14; i++) { c.rotate(Math.PI * 2 / 14); const l = i % 2 ? 122 : 74; c.fillStyle = i % 2 ? '#fff' : '#ffe27a'; c.beginPath(); c.moveTo(-9, 0); c.lineTo(0, -l); c.lineTo(9, 0); c.fill(); } const g = c.createRadialGradient(0, 0, 0, 0, 0, 46); g.addColorStop(0, '#fff'); g.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = g; c.fillRect(-46, -46, 92, 92); });
export class Fx {
  constructor(scene) {
    this.dust = 0xffffff; this.i = 0;
    this.p = Array.from({ length: 70 }, () => { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: soft, transparent: true, depthWrite: false })); s.visible = false; scene.add(s); return { s, v: V(0, 0, 0), k: 1 }; });
    this.star = new THREE.Sprite(new THREE.SpriteMaterial({ map: star, transparent: true, depthWrite: false, depthTest: false })); this.star.visible = false; scene.add(this.star); this.sk = 1;
  }
  puff(at, n = 8, size = .16, push = null) {
    for (let i = 0; i < n; i++) { const p = this.p[this.i = (this.i + 1) % this.p.length], a = Math.random() * 6.283, r = Math.random(); p.s.position.copy(at).setY(.04); p.v.set(Math.cos(a) * r, .5 + Math.random() * .9, Math.sin(a) * r).multiplyScalar(.8); if (push) p.v.addScaledVector(push, .5 + Math.random() * .5); p.k = 0; p.life = .45 + Math.random() * .4; p.size = size * (.6 + Math.random()); p.s.material.color.set(this.dust); p.s.visible = true; }
  }
  spark(at, size = 1) { this.star.position.copy(at); this.star.visible = true; this.star.material.rotation = Math.random() * 6; this.size = size; this.sk = 0; }
  update(dt, real) {
    for (const p of this.p) { if (!p.s.visible) continue; p.k += dt / p.life; if (p.k >= 1) { p.s.visible = false; continue; } p.v.y -= dt * 1.6; p.v.multiplyScalar(Math.exp(-dt * 2.4)); p.s.position.addScaledVector(p.v, dt); const z = p.size * (.6 + p.k * 1.8); p.s.scale.setScalar(z); p.s.position.y = Math.max(z * .5, p.s.position.y); p.s.material.opacity = .34 * (1 - p.k) ** 1.4; }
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
      if (!this.bounced && t >= this.path.t1) { this.bounced = true; if (!this.path.air) { const q = this.path.b; this.fx.puff(q, 9, .13, this.path.c.clone().sub(q).setY(0).normalize().multiplyScalar(1.4)); this.ring.position.set(q.x, .014, q.z); this.ring.visible = true; this.rk = 0; this.onBounce?.(); } }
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
