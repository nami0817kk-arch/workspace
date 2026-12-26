// 住む家。いまは海の見える部屋だけ。家具は決まった8か所に、3つずつの中から1つが見える。
// x は画面の左が＋。奥の壁が Z、カメラは手前（z の小さいほう）から見る。
import * as THREE from 'three';
import { cel, ink, LIGHT } from './look.js';

const Z = -4.7, X = 3.3, H = 2.75, SEAT = .44;
export const CX = -.35;   // いす・机・敷物の真ん中。画面の左に、人が立つ所を空ける
// 時刻。空・海・日（月）の色と高さ、部屋の光、壁の明るさ、明かりの強さ、床に差す光
const TIME = {
  day: { top: 0x3f9be0, mid: 0x9fdcf2, low: 0xf2fbf4, far: 0x3aa0cf, near: 0x1f78ae, sun: [.3, .95], disc: 0xffffff, glow: .25, lit: [1.10, 1.06, .98], shade: [.74, .76, .88], wall: 0xffffff, lamp: .15, beam: [0xfff3cf, .42], star: 0 },
  dusk: { top: 0x4a5fb4, mid: 0xf49a86, low: 0xffd486, far: 0xe8957e, near: 0x4d5690, sun: [.66, .52], disc: 0xfff0b8, glow: .9, lit: [1.14, .96, .80], shade: [.72, .58, .70], wall: 0xffdcc0, lamp: .6, beam: [0xffa964, .5], star: 0 },
  night: { top: 0x0b1540, mid: 0x26326e, low: 0x51609c, far: 0x33437f, near: 0x111d49, sun: [.36, .84], disc: 0xf6f3da, glow: .35, lit: [.98, .88, .80], shade: [.50, .47, .66], wall: 0x8f86a4, lamp: 1, beam: [0x8fa8ff, .16], star: 1 },
};
// 何か所目を見るか。[目の位置, 見る所, 広さ]
export const SPOTS = {
  sofa: [[-.8, 1.5, -10.6], [-.35, .75, -6], 48], table: [[0, 1.75, -9.6], [-.35, .4, -7.0], 54], rug: [[-.1, 2.5, -11.4], [-.35, .1, -7.2], 52], light: [[-.7, 1.5, -10.8], [-1.1, 1.55, -5.8], 50],
  curtain: [[.2, 1.55, -11.2], [.2, 1.5, -4.7], 52], wall: [[1.5, 1.5, -9], [2.5, 1.6, -4.7], 42], shelf: [[-1.3, 1.45, -9.2], [-2.45, 1.15, -4.7], 46], hobby: [[1.0, 1.4, -9.6], [2.15, .85, -6], 42],
};

const SKY = {
  vertexShader: 'varying vec2 u; varying float e; void main(){ u = uv; e = cameraPosition.x; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: `varying vec2 u; varying float e; uniform float t, glow, star; uniform vec3 top, mid, low, far, near, disc; uniform vec2 sun;
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void main(){
  vec2 p = vec2((1. - u.x) * 1.9 - e * .10, u.y); float H = .47, y = p.y; vec2 s = vec2(sun.x * 1.9, sun.y); vec3 c;
  if (y > H) {
    float a = (y - H) / (1. - H); c = mix(low, mid, smoothstep(0., .38, a)); c = mix(c, top, smoothstep(.3, 1., a));
    float d = distance(p, s); c += disc * glow * .5 * exp(-d * 4.5); c = mix(c, disc, smoothstep(.062, .056, d));
    float k = n(vec2(p.x * 2.6 + t * .012, y * 11.)) * .65 + n(vec2(p.x * 7. + t * .02, y * 26.)) * .35; c = mix(c, mix(low, disc, .5), smoothstep(.56, .74, k) * .62 * smoothstep(.04, .2, a) * (1. - star * .75));
    vec2 g = floor(p * 26.), j = .2 + .6 * vec2(h(g + 7.), h(g + 19.)); c += star * step(.72, h(g)) * (.55 + .45 * sin(t * 2. + h(g + 3.) * 40.)) * smoothstep(.12, .45, a) * smoothstep(.06 + .05 * h(g + 5.), .0, distance(fract(p * 26.), j)) * 1.6;
    // 岬と灯台
    vec2 q = p - vec2(.42, H + .045); if (abs(q.x) < .010 - q.y * .02 && q.y > 0. && q.y < .085) c = mix(vec3(.95), c, .12 + star * .45); if (length(q - vec2(0., .092)) < .010) c = vec3(1., .55 + .4 * star, .3); c += star * vec3(1., .8, .45) * exp(-distance(p, vec2(.42, H + .137)) * 34.) * pow(max(0., sin(t * 1.1)), 6.) * 1.6;
    float r = .085 * smoothstep(.02, .30, p.x) * smoothstep(.60, .34, p.x) + .012 * n(vec2(p.x * 30., 1.)); vec3 land = mix(near, vec3(.05, .09, .10), .45); if (y - H < r - .012) c = mix(land, low, .18);
  } else {
    float d = (H - y) / H; c = mix(far, near, smoothstep(0., .8, d)); float z = 1. / (d + .05);
    float w = n(vec2(p.x * 9. * z * .35 + t * .25, z * 7. + t * .9)); c += (w - .5) * .16 * (disc * .6 + .2) * smoothstep(0., .08, d);
    float g = n(vec2(p.x * 46. / (d + .35) * .4, y * 120. - t * 1.6)); c += disc * (glow * .9 + .12) * smoothstep(.62, .8, g) * exp(-abs(p.x - s.x) * 5.5 / (d + .34));
    c = mix(c, low, exp(-d * 26.) * .5);
  }
  gl_FragColor = vec4(c, 1.);
  #include <colorspace_fragment>
}` };

export function buildHouse(scene) {
  const g = new THREE.Group(), items = {}, tint = [], lamps = [], sway = []; g.visible = false; scene.add(g);
  const paint = (w, h, f) => { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; };
  const put = (geo, mat, x, y, z, line = .7) => { const m = new THREE.Mesh(geo, typeof mat === 'number' ? cel(mat, { rim: .15 }) : mat); m.position.set(x, y, z); m.receiveShadow = true; g.add(m); if (line) m.add(new THREE.Mesh(geo, ink(line))); return m; };
  const box = (w, h, d, mat, x, y, z, line) => put(new THREE.BoxGeometry(w, h, d), mat, x, y, z, line), rod = (r, h, mat, x, y, z, line, r2 = r) => put(new THREE.CylinderGeometry(r, r2, h, 20), mat, x, y, z, line);
  // 角の丸い箱。クッションに使う
  const soft = (w, h, d, mat, x, y, z, r = .07, line = .8) => { const s = new THREE.Shape(), a = w / 2 - r, b = d / 2 - r; s.absarc(a, b, r, 0, Math.PI / 2); s.absarc(-a, b, r, Math.PI / 2, Math.PI); s.absarc(-a, -b, r, Math.PI, Math.PI * 1.5); s.absarc(a, -b, r, Math.PI * 1.5, Math.PI * 2); const e = Math.min(.035, h / 3); return put(new THREE.ExtrudeGeometry(s, { depth: h - e * 2, bevelSize: e, bevelThickness: e, bevelSegments: 3, curveSegments: 6 }).translate(0, 0, -(h / 2 - e)).rotateX(-Math.PI / 2), mat, x, y, z, line); };
  const plain = (map, o = {}) => { const m = new THREE.MeshBasicMaterial({ map, ...o }); tint.push(m); return m; };
  const wallpic = (w, h, map, x, y, z = Z - .05) => put(new THREE.PlaneGeometry(w, h).rotateY(Math.PI), plain(map), x, y, z, 0);
  const shine = (w, h, color, x, y, z, k = 1) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h).rotateY(Math.PI), new THREE.MeshBasicMaterial({ map: halo, color, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false })); m.position.set(x, y, z); m.userData.k = k; g.add(m); lamps.push(m); return m; };
  const halo = paint(128, 128, c => { const r = c.createRadialGradient(64, 64, 0, 64, 64, 64); r.addColorStop(0, 'rgba(255,255,255,.9)'); r.addColorStop(.25, 'rgba(255,255,255,.38)'); r.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = r; c.fillRect(0, 0, 128, 128); });

  // ── 部屋 ──
  const boards = paint(1024, 1024, (c, w) => { for (let i = 0; i < 12; i++) { const x = i * w / 12; c.fillStyle = ['#c79a68', '#bf9160', '#cfa473', '#c4955f'][(i * 7) % 4]; c.fillRect(x, 0, w / 12, w); c.fillStyle = 'rgba(90,54,26,.10)'; for (let k = 0; k < 7; k++) c.fillRect(x + (k * 37 + i * 13) % 82, 0, 2, w); c.fillStyle = 'rgba(80,48,24,.45)'; c.fillRect(x, 0, 3, w); c.fillRect(x, (i * 389) % w, w / 12, 3); } }); boards.wrapS = boards.wrapT = THREE.RepeatWrapping; boards.repeat.set(2, 2.7);
  put(new THREE.PlaneGeometry(X * 2, 9).rotateX(-Math.PI / 2), cel(0xffffff, { map: boards, rim: 0 }), 0, .014, Z - 4.5, 0);
  const plaster = paint(16, 512, (c, w, h) => { const s = c.createLinearGradient(0, 0, 0, h); s.addColorStop(0, '#f7f3ea'); s.addColorStop(1, '#e2ddd0'); c.fillStyle = s; c.fillRect(0, 0, w, h); c.fillStyle = '#fffdf6'; c.fillRect(0, h * .955, w, h); }), wall = plain(plaster), side = plain(plaster); side.userData.dim = 0xd6d9e4;
  put(new THREE.PlaneGeometry(X * 2, H).rotateY(Math.PI), wall, 0, H / 2, Z, 0); put(new THREE.PlaneGeometry(X * 2, H), side, 0, H / 2, Z - 9, 0);
  for (const s of [-1, 1]) put(new THREE.PlaneGeometry(9, H).rotateY(-s * Math.PI / 2), side, s * X, H / 2, Z - 4.5, 0);
  put(new THREE.PlaneGeometry(X * 2, 9).rotateX(Math.PI / 2), plain(null), 0, H, Z - 4.5, 0); for (let i = 0; i < 5; i++) box(X * 2, .13, .16, 0xa9784a, 0, H - .06, Z - .9 - i * 1.7, .6);
  // 大きな窓。[x の真ん中, 幅, 下, 上]
  const [wx, ww, y0, y1] = [.2, 3.5, .34, 2.42], wh = y1 - y0, wy = (y0 + y1) / 2, sky = new THREE.ShaderMaterial({ ...SKY, uniforms: { t: { value: 0 }, glow: { value: 0 }, star: { value: 0 }, sun: { value: new THREE.Vector2() }, ...Object.fromEntries(['top', 'mid', 'low', 'far', 'near', 'disc'].map(k => [k, { value: new THREE.Color() }])) } });
  put(new THREE.PlaneGeometry(ww, wh).rotateY(Math.PI), sky, wx, wy, Z - .02, 0);
  for (const [w, h, x, y] of [[ww + .2, .1, 0, wh / 2], [.1, wh + .2, ww / 2, 0], [.1, wh + .2, -ww / 2, 0], [.055, wh, ww / 6, 0], [.055, wh, -ww / 6, 0]]) box(w, h, .1, 0xfffaf0, wx + x, wy + y, Z - .06, .6); box(ww + .4, .07, .3, 0xb98654, wx, y0 - .03, Z - .15, .8);
  // 窓台の貝と、小さな鉢
  rod(.065, .1, 0xd9774a, 1.55, y0 + .06, Z - .17, .6, .05); for (let i = 0; i < 8; i++) { const a = i * .8, m = put(new THREE.SphereGeometry(.05, 8, 6).scale(.5, 1.5, .5), [0x6fae78, 0x5b9a68][i % 2], 1.55 + Math.cos(a) * .05, y0 + .17 + (i % 3) * .02, Z - .17 + Math.sin(a) * .04, .5); m.rotation.z = -Math.cos(a) * .6; }
  for (const [x, r, c] of [[-1.2, .045, 0xf6e2d2], [-1.32, .03, 0xf0b9a4], [-1.08, .028, 0xffffff]]) put(new THREE.SphereGeometry(r, 12, 8).scale(1.2, .6, .9), c, x, y0 + r * .5, Z - .2, .5);
  // 床に落ちる窓の光
  const beam = new THREE.Mesh(new THREE.BufferGeometry(), new THREE.MeshBasicMaterial({ transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, vertexColors: true })); { const p = [], c = [], id = []; for (let i = 0; i < 3; i++) { const a = wx + ww * (i / 3 - .5) + .06, b = a + ww / 3 - .12, k = p.length / 3; for (const [x, z, v] of [[a, Z - .35, 1], [b, Z - .35, 1], [a - .9, Z - 4.4, 0], [b - .9, Z - 4.4, 0]]) { p.push(x, .036, z); c.push(v, v, v); } id.push(k, k + 1, k + 2, k + 1, k + 3, k + 2, k, k + 2, k + 1, k + 1, k + 2, k + 3); } beam.geometry.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); beam.geometry.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); beam.geometry.setIndex(id); g.add(beam); }

  // ── 家具。はじめの1つは、引っ越した日からある ──
  const item = (spot, ...fs) => { items[spot] = fs.map(f => { const n = g.children.length; f(); const l = g.children.slice(n); if (['sofa', 'table', 'rug'].includes(spot)) for (const m of l) m.position.x += CX; return l; }); };
  const legs = (x, z, w, d, h, color, r = .025) => { for (const a of [-1, 1]) for (const b of [-1, 1]) rod(r, h, color, x + a * w / 2, h / 2, z + b * d / 2, .5); };
  item('sofa', () => { // 木の長いす
    for (let i = 0; i < 3; i++) box(1.5, .05, .15, 0xb57f4c, 0, SEAT - .03, -6.13 + i * .17, .7); legs(0, -5.96, 1.3, .36, .4, 0x8a5c34, .03); for (let i = 0; i < 2; i++) box(1.5, .12, .04, 0xb57f4c, 0, .66 + i * .17, -5.7, .7); for (const s of [-1, 1]) box(.05, .5, .05, 0x8a5c34, s * .62, .64, -5.67, .6); soft(.4, .1, .36, 0xe8e2d2, .42, SEAT + .04, -6.0);
  }, () => { // 青い布の2人がけ
    const c = 0x4f8fa8, d = 0x5da0b8; soft(1.75, .26, .82, c, 0, .24, -5.95); for (const s of [-1, 1]) { soft(.74, .16, .7, d, s * .375, SEAT - .06, -6.02); soft(.2, .5, .84, c, s * .86, .36, -5.95); const b = soft(.74, .5, .2, d, s * .375, .7, -5.66); b.rotation.x = -.14; } legs(0, -5.95, 1.6, .64, .12, 0x7a5232, .03); const p = soft(.36, .36, .13, 0xf4efe2, .55, .66, -5.87); p.rotation.set(-.3, 0, .22);
  }, () => { // 大きな革のソファ
    const c = 0xb8693a, d = 0xc97a47; soft(2.5, .28, .92, c, 0, .24, -5.93); for (let i = -1; i < 2; i++) { soft(.72, .18, .78, d, i * .73, SEAT - .07, -6.02); const b = soft(.72, .54, .24, d, i * .73, .72, -5.62); b.rotation.x = -.16; } for (const s of [-1, 1]) soft(.24, .56, .96, c, s * 1.22, .38, -5.93); const b = soft(.5, .05, .9, 0xf1e7d3, -.95, SEAT + .05, -6.06, .04); b.rotation.y = .04; const p = soft(.38, .38, .13, 0x3f7f8f, .92, .68, -5.86); p.rotation.set(-.3, 0, -.2);
  });
  const cup = (x, y, z, c) => { rod(.042, .09, c, x, y + .045, z, .5, .034); };
  item('table', () => { for (let i = 0; i < 3; i++) box(.78, .1, .5, 0xd2a470, 0, .08 + i * .125, -7.1, .7); box(.82, .03, .54, 0xc4935c, 0, .4, -7.1, .7); cup(.18, .415, -7.1, 0x5f93b8); },
    () => { rod(.44, .045, 0xb57840, 0, .4, -7.1, .9); for (let i = 0; i < 3; i++) { const a = i * 2.1 + .5, m = rod(.024, .42, 0x8a5830, Math.cos(a) * .26, .2, -7.1 + Math.sin(a) * .26, .5); m.rotation.set(Math.sin(a) * .22, 0, -Math.cos(a) * .22); } cup(.16, .42, -7.16, 0x5f93b8); cup(-.12, .42, -7.04, 0xe79a84); box(.26, .025, .19, 0xf0ede2, -.05, .435, -7.28, .5).rotation.y = .3; },
    () => { const a = rod(.075, .95, 0xb39a7c, .1, .16, -7.12, .7, .05); a.rotation.set(0, .3, 1.45); const b = rod(.06, .8, 0xa58b6c, -.05, .27, -7.05, .7, .04); b.rotation.set(.5, -.5, 1.3); for (const s of [-1, 1]) rod(.045, .34, 0xb39a7c, s * .34, .19, -7.1, .6, .06).rotation.z = s * .25; const m = soft(1.15, .04, .62, new THREE.MeshBasicMaterial({ color: 0xbfeaf0, transparent: true, opacity: .5, depthWrite: false }), 0, .4, -7.1, .2, 0); m.renderOrder = 3; cup(.3, .42, -7.1, 0xffffff); cup(-.27, .42, -7.05, 0xe79a84); rod(.05, .2, 0x8fc7cf, 0, .52, -7.12, .5, .06); for (let i = 0; i < 5; i++) put(new THREE.SphereGeometry(.035, 8, 6), [0xffffff, 0xffd9c2, 0xf6a88f][i % 3], Math.cos(i * 1.4) * .06, .67 + (i % 2) * .05, -7.12 + Math.sin(i * 1.4) * .06, .5); });
  const carpet = (w, d, map) => { const m = put(new THREE.PlaneGeometry(w, d).rotateX(-Math.PI / 2), cel(0xffffff, { map, rim: 0 }), 0, .026, -7.15, 0); return m; };
  item('rug', () => {}, () => carpet(2.7, 1.9, paint(512, 360, (c, w, h) => { c.fillStyle = '#f3ecdc'; c.fillRect(0, 0, w, h); for (let i = 0; i < 9; i++) { c.fillStyle = i % 4 === 2 ? '#d9896a' : '#3f7f9f'; c.fillRect(0, 18 + i * 38, w, i % 3 ? 14 : 22); } c.fillStyle = '#f3ecdc'; for (let i = 0; i < 40; i++) c.fillRect(0, i * 9, 9, 4), c.fillRect(w - 9, i * 9, 9, 4); })),
    () => carpet(3.1, 2.3, paint(620, 460, (c, w, h) => { c.fillStyle = '#4f8f5a'; c.fillRect(0, 0, w, h); c.fillStyle = '#69ab6d'; c.fillRect(50, 40, w - 100, h - 80); c.fillStyle = 'rgba(255,255,255,.07)'; for (let i = 0; i < 700; i++) c.fillRect((i * 137) % w, (i * 83) % h, 5, 2); c.strokeStyle = '#fff'; c.lineWidth = 8; c.strokeRect(50, 40, w - 100, h - 80); c.strokeRect(50, 86, w - 100, h - 172); c.strokeRect(170, 86, w - 340, h - 172); c.beginPath(); c.moveTo(170, h / 2); c.lineTo(w - 170, h / 2); c.stroke(); c.fillStyle = 'rgba(255,255,255,.85)'; c.fillRect(w / 2 - 3, 24, 6, h - 48); })));
  const cord = (x, z, l) => rod(.006, l, 0x3a2f34, x, H - l / 2, z, 0), bulb = (r, x, y, z) => put(new THREE.SphereGeometry(r, 16, 12), new THREE.MeshBasicMaterial({ color: 0xfff2cc }), x, y, z, 0);
  item('light', () => { cord(-1.15, -6.3, .5); rod(.03, .07, 0x3a2f34, -1.15, H - .53, -6.3, .4); bulb(.055, -1.15, H - .62, -6.3); shine(1.5, 1.5, 0xffc46e, -1.15, H - .62, -6.35, .75); },
    () => { cord(-1.15, -6.3, .4); const m = put(new THREE.SphereGeometry(.27, 24, 18).scale(1, .9, 1), new THREE.MeshBasicMaterial({ color: 0xfff1d2 }), -1.15, H - .66, -6.3, .8); for (let i = 1; i < 7; i++) put(new THREE.TorusGeometry(.272 * Math.sin(i * Math.PI / 7), .004, 5, 28).rotateX(Math.PI / 2), 0xd9c19a, -1.15, m.position.y + .245 * Math.cos(i * Math.PI / 7), -6.3, 0); shine(2.3, 2.3, 0xffd08a, -1.15, H - .66, -6.6, .8); },
    () => { rod(.17, .03, 0xb98a36, -1.72, .03, -5.2, .7); rod(.014, 1.5, 0xd0a24a, -1.72, .78, -5.2, .5); put(new THREE.TorusGeometry(.2, .013, 8, 20, Math.PI), 0xd0a24a, -1.52, 1.53, -5.2, .5); put(new THREE.CylinderGeometry(.07, .19, .2, 22, 1, true), cel(0x2f5f58, { side: THREE.DoubleSide, rim: .3 }), -1.32, 1.46, -5.2, .7); bulb(.05, -1.32, 1.4, -5.2); shine(2.2, 2.2, 0xffb85c, -1.32, 1.36, -5.4, .85); });
  // 布はひだを付けて、風でゆっくり動かす
  const drape = (color, w, tie) => { for (const s of [-1, 1]) { const geo = new THREE.PlaneGeometry(w, 2.34, 26, 18), p = geo.attributes.position; for (let i = 0; i < p.count; i++) { const u = p.getX(i) / w + .5, v = .5 - p.getY(i) / 2.34, k = tie ? 1 - .62 * Math.exp(-(((v - .62) / .2) ** 2)) : 1; p.setXYZ(i, s * (ww / 2 + .14 - (s > 0 ? 1 - u : u) * w * k) , p.getY(i), -Math.sin(u * 34) * .045 * k); } geo.computeVertexNormals(); const m = put(geo, cel(color, { side: THREE.DoubleSide, rim: .3 }), wx, 1.36, Z - .2, 0); m.userData.rest = p.array.slice(); m.userData.s = s; sway.push(m); if (tie) box(.3, .05, .13, 0xd0a24a, wx + s * (ww / 2 - .02), 1.08, Z - .21, .5); } const r = rod(.018, ww + .7, 0x8a5c34, wx, 2.55, Z - .2, .5); r.rotation.z = Math.PI / 2; };
  item('curtain', () => {}, () => drape(0xfbf7ec, .72, false), () => drape(0x34507f, .8, true));
  const frame = (w, h, c, x, y) => box(w + .07, h + .07, .035, c, x, y, Z - .025, .7);
  item('wall', () => { [[2.36, 1.78, .34, .26, '#cc6a3f', '#ffffff'], [2.78, 1.66, .28, .34, '#3f8fcb', '#f0b13a']].forEach(([x, y, w, h, bg, col]) => { frame(w, h, 0xfffdf6, x, y); wallpic(w, h, paint(170, 130, (c, a, b) => { c.fillStyle = bg; c.fillRect(0, 0, a, b); c.fillStyle = '#ffdcc0'; c.beginPath(); c.arc(a / 2, 48, 17, 0, 7); c.fill(); c.fillStyle = '#4a3732'; c.beginPath(); c.arc(a / 2, 43, 18, Math.PI, 0); c.fill(); c.fillStyle = col; c.fillRect(a / 2 - 20, 66, 40, 70); }), x, y); }); },
    () => { frame(1.0, .66, 0x8a5c34, 2.58, 1.66); wallpic(1.0, .66, paint(600, 396, (c, w, h) => { c.fillStyle = '#e9dcbc'; c.fillRect(0, 0, w, h); c.fillStyle = '#b8a878'; for (const l of [[[60, 70], [170, 60], [210, 110], [160, 170], [120, 180], [70, 130]], [[150, 200], [200, 210], [210, 260], [175, 340], [150, 270]], [[280, 80], [350, 60], [370, 110], [330, 140], [285, 130]], [[290, 160], [370, 155], [400, 210], [350, 310], [310, 240]], [[370, 60], [520, 60], [560, 120], [500, 190], [440, 200], [390, 140]], [[470, 260], [540, 250], [560, 300], [500, 320]]]) { c.beginPath(); l.forEach(([x, y], i) => i ? c.lineTo(x, y) : c.moveTo(x, y)); c.closePath(); c.lineJoin = 'round'; c.lineWidth = 16; c.strokeStyle = '#b8a878'; c.stroke(); c.fill(); } const pin = [[498, 122], [330, 112], [302, 92], [130, 118], [516, 288]]; c.strokeStyle = '#c8463a'; c.lineWidth = 3; c.setLineDash([9, 7]); c.beginPath(); pin.forEach(([x, y], i) => i ? c.lineTo(x, y) : c.moveTo(x, y)); c.stroke(); pin.forEach(([x, y]) => { c.fillStyle = '#c8463a'; c.beginPath(); c.arc(x, y, 9, 0, 7); c.fill(); }); }), 2.58, 1.66); },
    () => { frame(1.02, .8, 0xe3cda6, 2.58, 1.62); wallpic(1.02, .8, paint(510, 400, (c, w, h) => { const s = c.createLinearGradient(0, 0, 0, h * .55); s.addColorStop(0, '#5f7fc6'); s.addColorStop(1, '#ffc59a'); c.fillStyle = s; c.fillRect(0, 0, w, h); c.fillStyle = '#fff0c0'; c.beginPath(); c.arc(330, 170, 34, 0, 7); c.fill(); c.fillStyle = '#3f6f9f'; c.fillRect(0, h * .52, w, h); for (let i = 0; i < 130; i++) { c.globalAlpha = .5; c.fillStyle = ['#2f5b8c', '#6fa0c0', '#ffd6a0'][i % 3]; const y = h * .53 + (i * 47) % 190; c.fillRect(i % 3 === 2 ? 260 + (i * 31) % 150 : (i * 97) % w, y, 60, 5); } c.globalAlpha = .28; for (let i = 0; i < 90; i++) { c.fillStyle = i % 2 ? '#fff' : '#7a5fa0'; c.fillRect((i * 71) % w, (i * 37) % 190, 52, 6); } c.globalAlpha = 1; for (const [x, col] of [[190, '#f4f0ea'], [226, '#5f8a78']]) { c.fillStyle = col; c.beginPath(); c.ellipse(x, 330, 17, 34, 0, 0, 7); c.fill(); c.fillStyle = x < 200 ? '#23262e' : '#e6c48c'; c.beginPath(); c.arc(x, 290, 13, 0, 7); c.fill(); } }), 2.58, 1.62); });
  const trophy = (x, y, z, h, c = 0xf0b13a) => { rod(h * .16, h * .16, 0x4a3a34, x, y + h * .08, z, .5, h * .2); rod(h * .04, h * .3, c, x, y + h * .3, z, .4, h * .06); put(new THREE.CylinderGeometry(h * .28, h * .1, h * .5, 18), c, x, y + h * .68, z, .6); for (const s of [-1, 1]) put(new THREE.TorusGeometry(h * .11, h * .025, 6, 14), c, x + s * h * .29, y + h * .72, z, .4); };
  const books = (x, y, n, z = Z - .2) => { for (let i = 0; i < n; i++) box(.038, .2 + (i * 7 % 4) * .018, .16, [0xc8584a, 0x3f7f9f, 0xe8c26a, 0x5f8a78, 0x8a6a9c][(i * 3) % 5], x - i * .042, y + .11, z, .5); }, plate = (x, y, r) => { put(new THREE.CylinderGeometry(r, r, .015, 28).rotateX(Math.PI / 2 - .15), 0xdfe6ee, x, y + r, Z - .12, .6); put(new THREE.CylinderGeometry(r * .62, r * .62, .018, 28).rotateX(Math.PI / 2 - .15), 0xf4f7fa, x, y + r, Z - .125, .4); };
  item('shelf', () => { box(.7, .42, .5, 0xcfa06a, -2.35, .22, Z - .4, .9); box(.56, .32, .42, 0xd9ad78, -2.42, .59, Z - .38, .9); box(.08, .012, .5, 0xe9dcc0, -2.35, .436, Z - .4, 0); trophy(-2.28, .75, Z - .36, .26); trophy(-2.52, .75, Z - .34, .18, 0xc9d2da); },
    () => { for (const s of [-1, 1]) box(.045, 1.72, .32, 0x9a693c, -2.42 + s * .58, .86, Z - .18, .8); for (let i = 0; i < 4; i++) box(1.12, .035, .31, 0xb98350, -2.42, .1 + i * .5, Z - .18, .7); books(-1.98, .12, 8); trophy(-2.62, .12, Z - .2, .3); trophy(-2.1, .62, Z - .2, .34); trophy(-2.42, .62, Z - .2, .24, 0xc9d2da); plate(-2.74, .62, .14); books(-2.2, 1.12, 11); rod(.05, .1, 0xf4efe2, -2.06, 1.17, Z - .2, .5); trophy(-2.35, 1.62, Z - .2, .3); },
    () => { box(1.3, 2.06, .02, 0x243348, -2.42, 1.06, Z - .02, .4); for (const s of [-1, 1]) box(.05, 2.1, .38, 0x2c3f58, -2.42 + s * .65, 1.05, Z - .2, .8); for (const y of [.06, 2.1]) box(1.35, .08, .4, 0x2c3f58, -2.42, y, Z - .2, .8); for (let i = 0; i < 3; i++) { const y = .1 + i * .66; if (i) box(1.24, .02, .34, new THREE.MeshBasicMaterial({ color: 0xbfe6ee, transparent: true, opacity: .55 }), -2.42, y, Z - .2, 0); shine(1.7, .95, 0xffc97a, -2.42, y + .42, Z - .06, .55); [[-.42, .34], [-.06, .44], [.36, .3]].forEach(([x, h], k) => (i + k) % 4 === 3 ? plate(-2.42 + x, y + .01, .17) : trophy(-2.42 + x, y + .01, Z - .22, h, (i + k) % 3 === 1 ? 0xdfe6ee : 0xf0b13a)); } const m = box(1.24, 1.96, .012, new THREE.MeshBasicMaterial({ color: 0xd8f2ff, transparent: true, opacity: .09, depthWrite: false }), -2.42, 1.08, Z - .39, 0); m.renderOrder = 4; });
  // ギターは、弾く人の手元にも出す
  const guitar = parent => { const G = new THREE.Group(), add = (geo, c, x, y, z, l = .7) => { const m = new THREE.Mesh(geo, typeof c === 'number' ? cel(c, { rim: .3 }) : c); m.position.set(x, y, z); if (l) m.add(new THREE.Mesh(geo, ink(l))); G.add(m); return m; }, s = new THREE.Shape(); s.moveTo(0, -.24); s.bezierCurveTo(.25, -.24, .25, .02, .13, .05); s.bezierCurveTo(.1, .09, .16, .12, .14, .19); s.bezierCurveTo(.11, .26, -.11, .26, -.14, .19); s.bezierCurveTo(-.16, .12, -.1, .09, -.13, .05); s.bezierCurveTo(-.25, .02, -.25, -.24, 0, -.24);
    add(new THREE.ExtrudeGeometry(s, { depth: .085, bevelEnabled: false, curveSegments: 14 }).translate(0, 0, -.0425), 0xd98f42, 0, 0, 0, .9); add(new THREE.CylinderGeometry(.045, .045, .004, 22).rotateX(Math.PI / 2), 0x3a2418, 0, .06, .044, 0); add(new THREE.BoxGeometry(.12, .018, .014), 0x5a3420, 0, -.1, .048, .4); add(new THREE.BoxGeometry(.05, .5, .025), 0x6a4228, 0, .46, .04, .6); add(new THREE.BoxGeometry(.07, .13, .02), 0x8a5a34, 0, .76, .034, .6); for (let i = 0; i < 4; i++) add(new THREE.BoxGeometry(.0025, .8, .002), 0xf6f0dc, -.015 + i * .01, .28, .056, 0); parent.add(G); return G; };
  item('hobby', () => {}, () => { const m = guitar(g); m.position.set(2.2, .48, -6.0); m.rotation.set(.16, Math.PI + .35, 0); for (const s of [-1, 1]) { const l = rod(.012, .5, 0x3a3f4a, 2.2 + s * .12, .22, -5.95, .4); l.rotation.z = s * .3; } const s = rod(.17, .04, 0x9a693c, 2.75, .44, -6.4, .7); legs(2.75, -6.4, .2, .2, .42, 0x7a5232, .014); },
    () => { for (let i = 0; i < 3; i++) { const a = i * 2.1 + .3, m = rod(.013, 1.15, 0x2b2f3a, 2.15 + Math.cos(a) * .2, .55, -6.0 + Math.sin(a) * .2, .4); m.rotation.set(-Math.sin(a) * .36, 0, Math.cos(a) * .36); } box(.2, .14, .1, 0x2b2f3a, 2.15, 1.2, -6.0, .8); box(.08, .05, .07, 0x3a404e, 2.15, 1.29, -6.0, .5); put(new THREE.CylinderGeometry(.055, .06, .13, 20).rotateX(Math.PI / 2), 0x3a404e, 2.15, 1.19, -5.9, .6); put(new THREE.CylinderGeometry(.045, .045, .01, 20).rotateX(Math.PI / 2), 0x8fc7e8, 2.15, 1.19, -5.83, 0); [[2.95, 1.3], [2.72, 1.08], [3.05, .98]].forEach(([x, y], i) => { box(.27, .2, .012, 0xffffff, x, y - .28, Z - .03, .5).rotation.z = (i - 1) * .06; const q = wallpic(.23, .15, paint(92, 60, c => { c.fillStyle = ['#ffb98a', '#8fd0ea', '#2f3f7a'][i]; c.fillRect(0, 0, 92, 60); c.fillStyle = ['#7a6a9c', '#3f8fb0', '#1a2650'][i]; c.fillRect(0, 34, 92, 30); c.fillStyle = '#fff6d0'; c.beginPath(); c.arc(60, 24, 7, 0, 7); c.fill(); }), x, y - .27, Z - .045); q.rotation.z = (i - 1) * .06; }); });
  // 画架。絵描きがいるときだけ
  const from = g.children.length; for (const s of [-1, 1]) box(.035, 1.55, .035, 0xa8754a, 1.27 + s * .22, .77, -5.75, .6).rotation.z = s * .08; box(.62, .04, .1, 0xa8754a, 1.27, .76, -5.82, .6); box(.66, .56, .03, 0xf6f0e4, 1.27, 1.07, -5.82, .8); wallpic(.62, .52, paint(310, 260, (c, w, h) => { const s = c.createLinearGradient(0, 0, 0, 140); s.addColorStop(0, '#6f80c0'); s.addColorStop(1, '#ffc090'); c.fillStyle = s; c.fillRect(0, 0, w, 140); c.fillStyle = '#5a7fa8'; c.fillRect(0, 130, w, 70); c.fillStyle = '#f8f2e6'; c.fillRect(0, 196, w, 70); c.fillStyle = '#fff2c0'; c.beginPath(); c.arc(200, 104, 20, 0, 7); c.fill(); for (let i = 0; i < 40; i++) { c.globalAlpha = .5; c.fillStyle = ['#ffd6a0', '#3f6590'][i % 2]; c.fillRect((i * 67) % w, 134 + (i * 23) % 70, 34, 4); } }), 1.27, 1.07, -5.84); const easel = g.children.slice(from);

  let night = 0, busy = false;   // busy: ギターを弾いている（立ては空になる）
  return {
    seat: SEAT, guitar,
    // set は { sofa: 0〜2, … }。painting は画架を出すか
    show(on, { set = {}, time = 'dusk', painting = false, playing = false } = {}) {
      g.visible = on; if (!on) return; const d = TIME[time], u = sky.uniforms;
      for (const [k, l] of Object.entries(items)) l.forEach((ms, i) => ms.forEach(m => m.visible = i === (set[k] ?? 0)));  busy = playing; this.near('');  for (const m of easel) m.visible = painting;
      for (const k of ['top', 'mid', 'low', 'far', 'near', 'disc']) u[k].value.set(d[k]); u.sun.value.set(...d.sun); u.glow.value = d.glow; u.star.value = d.star;
      for (const m of tint) { m.color.set(d.wall); if (m.userData.dim) m.color.multiply(new THREE.Color(m.userData.dim)); } for (const m of lamps) m.material.opacity = m.userData.k * d.lamp; beam.material.color.set(d.beam[0]); beam.material.opacity = d.beam[1]; night = d.star;
      LIGHT.uLit.value.setRGB(...d.lit); LIGHT.uShade.value.setRGB(...d.shade); LIGHT.uRim.value.setRGB(...(night ? [1.0, .72, .42] : [.7, .62, .5]));
    },
    // 趣味の場所を見ている間は、ギターを立てに戻して見せる
    near(spot) { const l = items.hobby[1]; for (const m of l) if (m.isGroup) m.visible = l[1].visible && !(busy && spot !== 'hobby'); return busy && spot !== 'hobby'; },
    update(t) {
      if (!g.visible) return; sky.uniforms.t.value = t;
      for (const m of sway) { if (!m.visible) continue; const p = m.geometry.attributes.position, r = m.userData.rest; for (let i = 0; i < p.count; i++) { const v = .5 - r[i * 3 + 1] / 2.34; p.setXYZ(i, r[i * 3], r[i * 3 + 1], r[i * 3 + 2] - v * v * (.06 + .05 * Math.sin(t * .8 + m.userData.s + r[i * 3] * 2))); } p.needsUpdate = true; }
    },
  };
}
